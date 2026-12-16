extends RefCounted
const Business=preload("res://locations/scrapyard/business.gd")

static func first_trip(story) -> String:
    if story.stage==0 or story.business.first_sale or not story.trade.sellable(story):return ""
    for stop in ["Автомойка","Автосервис","Шиномонтаж"]:
        if not story.trade.prepared.has(stop):return stop
    return "Дом бабушки" if story.registry.data.done.has("first_dealer_referral") else "Автосалон"

static func quest_title(story) -> String:
    match first_trip(story):
        "Автомойка":return "Помой машину"
        "Автосервис":return "Обслужи машину"
        "Шиномонтаж":return "Заедь на шиномонтаж"
        "Автосалон":return "Найди покупателя в автосалоне"
        "Дом бабушки":return "Продай машину бабушке"
    return "Первые детали" if not story.business.first_sale else "Развитие бизнеса"

static func quest_text(story) -> String:
    match first_trip(story):
        "Автомойка":return "Помой кузов первой машины."
        "Автосервис":return "Заедь в бокс автосервиса и пройди обслуживание."
        "Шиномонтаж":return "Заедь на шиномонтаж и отбалансируй колёса."
        "Автосалон":return "Поезжай в автосалон и узнай, кто хочет купить машину."
        "Дом бабушки":return "Покупательница живёт неподалёку. Поезжай к её дому."
    if story.business.first_sale:return "Развивай своё дело и собирай следующие машины."
    if story.stage==0:return "Поговори с владельцем свалки."
    if story.stage==1:return "Обыщи одну из куч хлама."
    if story.installed_total()==story.total_slots():return "Первая машина полностью собрана. Садись за руль!"
    if story.can_roll():return "Можно ехать! Для надёжности купи радиатор и двери на рынке."
    if not story.carried.is_empty() or not story.items.is_empty():return "Подойди к кузову и нажми на доступную деталь, чтобы установить её."
    return "Собери первую машину: "+str(story.installed_total())+" / "+str(story.total_slots())+" деталей."

static func next_slot(story) -> int:
    var slots: Array=story.assembly_slots()
    for i in slots.size():
        var slot: Dictionary=slots[i]
        if not slot.candidate.is_empty() and slot.candidate.condition>0 and (slot.current.is_empty() or slot.current.condition<=0):return i
    return -1

static func goal(story) -> Array:
    if story.first_trip()!="":return [story.quest_title(),"_first_trip",[]]
    if story.stage==0:return ["Поговори с владельцем свалки","enter_yard",[]]
    if story.business.needs_shell and story.registry.data.done.has("first_sale_lesson") and not story.registry.data.done.has("second_shell_bought"):return ["Купи новый кузов на свалке","enter_yard",[]]
    for id in ["trial","deal"]:
        if story.quest_done(id) and not story.claimed.has(id):
            return ["Забери награду · %d ₽" % story.QUEST_REWARDS[id],"_claim",[id]]
    if story.business.needs_shell:
        if story.business.level==0 and story.business.first_sale and story.player.rubles>=Business.PRICES[0]:return ["Выкупи разборку","go",["business"]]
        if not story.club.reserve.is_empty():return ["Забери авто из гаражей","go",["club"]]
        return ["Выбери следующую машину","_open_garage",[]]
    if not story.trade.ready(story):
        var index := next_slot(story)
        if index>=0:return ["Установи · "+str(story.assembly_slots()[index].name),"_install_next",[]]
        for batch in story.remaining.values():
            if not batch.is_empty() and not story.can_roll():
                return ["Обыщи кучу на свалке" if story.stage==1 else "Ищи детали · собрано %d / %d" % [story.installed_total(),story.total_slots()],"enter_yard",[]]
        return ["Купи детали на рынке","_market",[]]
    if not story.trade.sellable(story):
        if next_slot(story)>=0:return ["Установи детали для продажи","_install_next",[]]
        return ["Купи запчасти" if story.car_at_delivery("Рынок") else "Доедь до рынка за деталями","_parts_market",[]]
    if not story.quest_done("trial"):return ["Обкатка · %d / 50 м" % story.trial_meters,"_request_drive",[]]
    if story.business.level==0 and story.player.rubles>=1200:return ["Предложение хозяина · выкуп","go",["business"]]
    if story.business.level in [1,2] and story.player.rubles>=Business.PRICES[story.business.level]:return ["Улучши свалку","_manage",["Свалка"]]
    if story.business.level>=3 and not story.firms.first_hire:return ["Найми разборщика","_manage",["Свалка"]]
    if story.registry.data.active.plate=="":return ["Зарегистрируй авто","go",["registry"]]
    return ["Оцени авто в автосалоне","_visit",["Автосалон"]]

