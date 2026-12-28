extends SakuraZone

## 5-2-2　達人の間合
## 達人の間合は整数である。達人の間合は2である。
func master_distance(board: Board) -> int:
	return 2

func headroom(board: Board) -> int:
	return 10-sakura

func distancable(board: Board) -> bool:
	return sakura > master_distance(board)
