extends RefCounted
## Grup 13: tek bir kayıt dosyasını arka plan iş parçacığında yazar; oyun karesi dosya işlemini beklemez.
## Kurallar (veri güvenliği):
##   - Veri ana iş parçacığında derin kopyalanır; iş parçacığı canlı sözlüklere dokunmaz.
##   - Aynı anda en fazla bir yazma vardır. Yazma sürerken yeni kayıt gelirse yalnızca en sonuncusu
##     bekler ve önceki bitince yazılır (sıra korunur, eski veri yeniyi ezmez).
##   - join(): süren yazmayı bekler, bekleyeni hemen yazar. Sahibi, eşzamanlı kayıttan, dosyayı
##     okumadan/silmeden ve uygulama arka plana giderken/kapanırken join() çağırır.
##   - Sonuç (başarılı mı) on_done ile ana iş parçacığında bildirilir; sahibi hatada yeniden dener.
## Kullanım: var w := AsyncSaveWriter.new(); w.on_done = func(ok): ...; w.write(path, data); her karede w.poll()

const SafeSave := preload("res://scripts/SafeSave.gd")

var on_done: Callable
var _task: int = -1
var _pending_path: String = ""
var _pending_data: Variant = null
var _mutex := Mutex.new()
var _thread_ok: bool = true
var last_write_usec: int = 0


func busy() -> bool:
	return _task != -1 or _pending_data != null


func write(path: String, data: Dictionary) -> void:
	var copy: Dictionary = data.duplicate(true)
	if _task != -1 and not WorkerThreadPool.is_task_completed(_task):
		_pending_path = path
		_pending_data = copy
		return
	_finish()
	_start(path, copy)


## Her karede çağrılır: biten yazmanın sonucunu bildirir, bekleyen varsa onu başlatır. Hâlâ iş varsa true.
func poll() -> bool:
	if _task != -1 and WorkerThreadPool.is_task_completed(_task):
		_finish()
	if _task == -1 and _pending_data != null:
		var p: String = _pending_path
		var d: Dictionary = _pending_data
		_pending_data = null
		_start(p, d)
	return busy()


## Her şey diske inene kadar bekler (bekleyen kayıt dahil, eşzamanlı yazılır).
func join() -> void:
	_finish()
	if _pending_data != null:
		var d: Dictionary = _pending_data
		_pending_data = null
		var t0: int = Time.get_ticks_usec()
		var ok: bool = SafeSave.write_json(_pending_path, d)
		last_write_usec = Time.get_ticks_usec() - t0
		if on_done.is_valid():
			on_done.call(ok)


func _start(path: String, data: Dictionary) -> void:
	_task = WorkerThreadPool.add_task(_run.bind(path, data), false, "RelicGrid kayıt")


func _run(path: String, data: Dictionary) -> void:
	var t0: int = Time.get_ticks_usec()
	var ok: bool = SafeSave.write_json(path, data)
	_mutex.lock()
	_thread_ok = ok
	last_write_usec = Time.get_ticks_usec() - t0
	_mutex.unlock()


func _finish() -> void:
	if _task == -1:
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_mutex.lock()
	var ok: bool = _thread_ok
	_mutex.unlock()
	if on_done.is_valid():
		on_done.call(ok)
