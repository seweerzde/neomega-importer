package placer

import (
	"fmt"
	"sync"
	"sync/atomic"
	"time"

	"github.com/OmineDev/neomega-core/neomega"
	"github.com/OmineDev/neomega-core/neomega/chunks/define"

	"neomega-importer/internal/building"
)

// Result 是一次导入的结果
type Result struct {
	Total   int // 总方块数
	Done    int // 成功放置数
	Failed  int // 失败数
	Skipped int // 解析时跳过数
}

// Placer 通过 setblock 命令将建筑放置到服务器
type Placer struct {
	cmdHelper neomega.CommandHelper

	batch    int           // 并发 worker 数
	maxRetry int           // 单个方块最大重试次数
	timeout  time.Duration // 单个命令超时

	reportInterval time.Duration

	total     atomic.Int64
	done      atomic.Int64
	failed    atomic.Int64
	cancelled atomic.Bool
	cancelCb  atomic.Value // func()
}

// New 创建一个放置器
// cmdHelper 来自 omegaCore.GetBotAction()
func New(cmdHelper neomega.CommandHelper) *Placer {
	return &Placer{
		cmdHelper:      cmdHelper,
		batch:          32,
		maxRetry:       2,
		timeout:        3 * time.Second,
		reportInterval: 500 * time.Millisecond,
	}
}

// SetBatch 设置并发 worker 数
func (p *Placer) SetBatch(n int) {
	if n > 0 {
		p.batch = n
	}
}

// SetMaxRetry 设置重试次数
func (p *Placer) SetMaxRetry(n int) {
	if n >= 0 {
		p.maxRetry = n
	}
}

// SetTimeout 设置单命令超时
func (p *Placer) SetTimeout(d time.Duration) {
	if d > 0 {
		p.timeout = d
	}
}

// Cancel 取消当前导入
func (p *Placer) Cancel() {
	p.cancelled.Store(true)
}

// IsCancelled 返回是否已取消
func (p *Placer) IsCancelled() bool {
	return p.cancelled.Load()
}

// Place 将建筑放置到指定原点（origin 为建筑最小角的绝对坐标）
// onProgress 在进度变化时回调（可能为 nil）
func (p *Placer) Place(b *building.Building, origin define.CubePos, onProgress func(done, total, failed int)) *Result {
	p.cancelled.Store(false)
	p.total.Store(int64(len(b.Blocks)))
	p.done.Store(0)
	p.failed.Store(0)

	if len(b.Blocks) == 0 {
		return &Result{Total: 0, Done: 0, Failed: 0, Skipped: b.Skipped}
	}

	blockChan := make(chan building.Block, p.batch)
	var wg sync.WaitGroup

	// 进度上报协程
	stop := make(chan struct{})
	if onProgress != nil {
		go func() {
			ticker := time.NewTicker(p.reportInterval)
			defer ticker.Stop()
			for {
				select {
				case <-stop:
					return
				case <-ticker.C:
					onProgress(int(p.done.Load()+p.failed.Load()), int(p.total.Load()), int(p.failed.Load()))
				}
			}
		}()
	}

	// worker 池
	workerCount := p.batch
	if workerCount > len(b.Blocks) {
		workerCount = len(b.Blocks)
	}
	for i := 0; i < workerCount; i++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for blk := range blockChan {
				if p.cancelled.Load() {
					return
				}
				if p.placeOne(blk, origin) {
					p.done.Add(1)
				} else {
					p.failed.Add(1)
				}
			}
		}()
	}

	// 派发任务
	for _, blk := range b.Blocks {
		if p.cancelled.Load() {
			break
		}
		blockChan <- blk
	}
	close(blockChan)
	wg.Wait()
	close(stop)

	if onProgress != nil {
		onProgress(int(p.done.Load()+p.failed.Load()), int(p.total.Load()), int(p.failed.Load()))
	}
	return &Result{
		Total:   len(b.Blocks),
		Done:    int(p.done.Load()),
		Failed:  int(p.failed.Load()),
		Skipped: b.Skipped,
	}
}

// placeOne 放置单个方块，成功返回 true
func (p *Placer) placeOne(blk building.Block, origin define.CubePos) bool {
	pos := define.CubePos{
		origin[0] + blk.X,
		origin[1] + blk.Y,
		origin[2] + blk.Z,
	}
	for attempt := 0; attempt <= p.maxRetry; attempt++ {
		if p.cancelled.Load() {
			return false
		}
		cmd := p.cmdHelper.SetBlockCmd(pos, blk.SetBlockString)
		resp := cmd.AsWebSocket().SendAndGetResponse().SetTimeout(p.timeout)
		output := resp.BlockGetResult()
		if output != nil && output.SuccessCount > 0 {
			return true
		}
	}
	return false
}

// DescribeCommand 生成命令描述（用于帮助信息）
func DescribeCommand(pos define.CubePos, blockString string) string {
	return fmt.Sprintf("setblock %d %d %d %s", pos[0], pos[1], pos[2], blockString)
}
