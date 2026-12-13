extends RefCounted
## Local alpha balance; all amounts are integer rubles. No real-money transactions.
const DAY_SECONDS:=240.0
const CATALOG={"engine":1800,"suspension":950,"wheel":420,"seat":550,"battery":450,"starter":380,"radiator":550,"doors":700,
    "metal":100,"radio":310,"drill":640,"tv":850,"ring":460,"chain":920,"cap":180,"jacket":590}
const LIMITS={"engine":2,"suspension":2,"wheel":8,"seat":2,"battery":2,"starter":2,"radiator":2,"doors":2,
    "metal":8,"radio":3,"drill":2,"tv":2,"ring":3,"chain":2,"cap":4,"jacket":3}
const STALLS := [
    ["engine","suspension","wheel","seat","battery","starter","radiator","doors"],
    ["metal"],["radio","drill","tv"],["ring","chain"],["cap","jacket"]
]
var seconds:=0.0
var speed:=1
var bought: Dictionary={}
var journal: Array=[]
var salvage_day: Dictionary={}
func day() -> int:
    return floori(seconds/DAY_SECONDS)+1
func elapsed_text() -> String:
    var days:=floori(seconds/DAY_SECONDS)
    var years:=days/365
    var remainder:=days%365
    var months:=remainder/30
    var rest:=remainder%30
    var parts: Array[String]=[]
    if years>0:parts.append(str(years)+" г.")
    if months>0:parts.append(str(months)+" мес.")
    if rest>0 or parts.is_empty():
        var ending:="дней"
        if rest%100 not in [11,12,13,14]:
            if rest%10==1:ending="день"
            elif rest%10 in [2,3,4]:ending="дня"
        parts.append(str(rest)+" "+ending)
    return " ".join(parts)
func clock_text() -> String:
    var mins:=floori(fposmod(seconds,DAY_SECONDS)*6.0)
    return "День %d · %02d:%02d" % [day(),mins/60,mins%60]
func advance(delta: float) -> bool:
    var previous:=day()
    seconds+=maxf(0.0,delta)*speed
    if day()!=previous:
        bought.clear()
        return true
    return false
func factor(id: String) -> float:
    # Deterministic daily quote, unaffected by reopening/reloading the market.
    return .90+float(posmod(hash(id)+day()*37,21))*.01
func buy_price(id: String) -> int:
    if not CATALOG.has(id):return 0
    return maxi(1,roundi(float(CATALOG[id])*factor(id)))
func condition(id: String) -> int:
    return 70+posmod(hash(id)+day()*13,21)
func available(id: String) -> int:
    return maxi(0,int(LIMITS.get(id,0))-int(bought.get(id,0)))
func sell_price(item: Dictionary) -> int:
    var id:=str(item.get("id",""))
    var quality:=clampi(int(item.get("condition",0)),0,100)
    if id=="metal":
        # One loose heap find is a small scrap lot, sold by material quality.
        return roundi((35.0+quality*.35)*factor(id))
    if not CATALOG.has(id):return 0
    # Bounded by 55% of purchase price, including across day changes.
    return maxi(1,roundi(float(buy_price(id))*(.20+.35*quality/100.0)))
func record(kind: String,item: Dictionary,amount: int) -> void:
    journal.push_front({"day":day(),"time":clock_text(),"kind":kind,"name":str(item["name"]),"amount":amount})
    if journal.size()>100:journal.resize(100)
func snapshot() -> Dictionary:
    return {"seconds":seconds,"speed":speed,"bought":bought.duplicate(true),"journal":journal.duplicate(true),"salvage_day":salvage_day.duplicate(true)}
func restore(data: Dictionary) -> void:
    seconds=clampf(float(data.get("seconds",0.0)),0.0,315360000.0)
    speed=int(data.get("speed",1))
    if speed not in [1,2,4]:speed=1
    bought=data.get("bought",{}) if data.get("bought") is Dictionary else {}
    journal=data.get("journal",[]) if data.get("journal") is Array else []
    salvage_day=data.get("salvage_day",{}) if data.get("salvage_day") is Dictionary else {}
    if journal.size()>100:journal.resize(100)
