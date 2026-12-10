extends RefCounted
## Local prototype balance. One delivered wreck yields parts revenue and one lot of scrap.
const LEVEL_NAMES := ["Двор", "Двор", "Верстак", "Подъёмник", "Погрузчик", "Линия разборки"]
const PRICES := [1200, 700, 1600, 2400, 3600]
const CREW_PRICE := 650
const DELIVERY_PRICE := 450
const DELIVERY_SIZE := 3
const PARTS_VALUE := 420
const SCRAP_VALUE := 85
var level := 0
var crew := false
var stock := 0
var scrap := 0
var elapsed := 0.0
var sentence_pending := false
var needs_shell := false
var first_sale := false

func cycle_seconds() -> float:
    return 40.0 / maxi(level, 1)

func snapshot() -> Dictionary:
    return {"level":level, "needs_shell":needs_shell,"crew":crew, "stock":stock, "scrap":scrap,
        "elapsed":elapsed, "first_sale":first_sale,"sentence_pending":sentence_pending}

func restore(data: Dictionary) -> void:
    level = clampi(int(data.get("level", 0)), 0, 5)
    crew = bool(data.get("crew", false)) and level > 0
    stock = maxi(0, int(data.get("stock", 0)))
    scrap = maxi(0, int(data.get("scrap", 0)))
    elapsed = clampf(float(data.get("elapsed", 0)), 0, cycle_seconds())
    sentence_pending = bool(data.get("sentence_pending", false))
    needs_shell = bool(data.get("needs_shell", false))
    first_sale = bool(data.get("first_sale", false))

func dismantle() -> int:
    if level == 0 or stock == 0:
        return 0
    stock -= 1
    scrap += 1
    return PARTS_VALUE

func advance(seconds: float) -> int:
    if not crew or stock == 0:
        return 0
    elapsed += maxf(seconds, 0)
    var finished := mini(stock, floori(elapsed / cycle_seconds()))
    stock -= finished
    scrap += finished
    elapsed = fmod(elapsed, cycle_seconds()) if stock > 0 else 0.0
    return finished * PARTS_VALUE
