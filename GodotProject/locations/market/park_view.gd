extends RefCounted
const TITLES={"park":"Мой автопарк","registry":"МРЭО · регистрация","plates":"Мои номера","special":"Особые товары · номера","boxes":"Мои гаражи","jail":"Тюрьма","impound":"Штрафстоянка","messages":"Письма и события","history":"История автомобилей","inspect":"Осмотр автомобиля"}
const CHAPTERS=[
["С нуля","Хозяин · Денег за смену нет. Каждая собранная машина твоя.",["intro","find","fit","built"]],
["Первые километры","Наставник · Проверь тормоза и не забудь про пешеходов.",["drive","horn","stop"]],
["Бабушкина мечта","Бабушка · Давно мечтала снова сесть за руль.",["visitДом бабушки","first"]],
["Сам себе хозяин","Хозяин · Готов передать тебе двор. Сперва разберись с заказами.",["yard","delivery","work","scrap","workbench"]],
["Моя машина","Инспектор · Первая выдача бесплатна. Номер можно оставить себе.",["second","visitМРЭО","issue","inspect"]],
["Предпродажная подготовка","Механик · За чистую и исправную машину дадут больше.",["Автомойка","Шиномонтаж","Автосервис","dealer"]],
["Мой автопарк","Сосед · Во дворе тесно? Посмотри боксы напротив дома.",["park","pair","select","box","stored"]],
["Счастливый билет · дополнительно","Ведущий · Можно сначала посмотреть шоу бесплатно.",["watch","join","draw","open","show"]],
["Первая команда","Кадры · У первого разборщика есть комната на свалке.",["lift","visitЦентр занятости","hire","shift","train","expand","ownХостел"]],
["Красивые номера","Коллекционер · Открой особую лавку, я загляну.",["ownРынок","special","saveplate","sellplate"]],
["Большая логистика","Диспетчер · Загрузи вагон, дождись отправления.",["ownПереработка","visitПрокат","ownСклад","ship","rail"]],
["Автомобильная империя","Наставник · Помни, с чего ты начинал.",["ten","twenty","premium","manager","empire"]]]
const TASKS={"intro":"Поговори с хозяином","find":"Найди запчасть","fit":"Поставь деталь","built":"Собери 11 из 11","drive":"Проедь 50 м","horn":"Подай сигнал","stop":"Припаркуйся и выйди","first":"Продай машину бабушке","yard":"Выкупи свалку","delivery":"Закажи кузова","work":"Разбери кузов","scrap":"Сдай металл","workbench":"Свалка · ур. 2","second":"Собери второе авто","issue":"Получи номер","inspect":"Осмотри авто","dealer":"Продай авто в салоне","park":"Оставь готовое авто в городе","pair":"Владей двумя авто","select":"Смени машину","box":"Купи личный бокс","stored":"Поставь авто в бокс","watch":"Стань зрителем","join":"Внеси 10 444 ₽","draw":"Вытяни жребий","open":"Открой контейнер","show":"Досмотри шоу","lift":"Свалка · ур. 3","hire":"Найми разборщика","shift":"Дождись первой смены","train":"Обучи сотрудника","expand":"Купи второй бизнес","special":"Рынок · ур. 2","saveplate":"Сохрани номер","sellplate":"Продай номер","ship":"Отправь лом на поезд","rail":"Получи выручку","ten":"Собери 10 бюджетных","twenty":"Собери 10 среднего класса","premium":"Собери премиум","manager":"Назначь управляющего","empire":"Выкупи автосалон","release":"Отбыть срок","redeem":"Вернуть авто","spin":"Испытать удачу","tune":"Тюнинг в ГСК","home":"Купить дом","clean":"500 м без аварий","gold":"Три одинаковые цифры","four":"Купить все гаражи","meet":"Встретить свою бывшую машину"}

static func tasks(ui):
    var s=ui.story
    var d=s.registry.data
    s.registry.progress(s)
    ui._text(ui.list,"Сюжет · за этап +10 реп. и 75 ₽. За регистрацию вместо рублей — прокрутка.",20)
    var groups=CHAPTERS.duplicate()
    groups.append(["Побочные задания и достижения","",["tune","home","clean","gold","four","meet","spin","redeem","release"]])
    for i in groups.size():
        var row:Array=groups[i]
        var done:int=row[2].filter(func(k):return d.done.has(k)).size()
        var pending:int=row[2].filter(func(k):return d.done.has(k) and not d.claimed.has(k)).size()
        var label:="%s   %d/%d"%[row[0],done,row[2].size()]
        ui._button(ui.list,label+("  +%d"%pending if pending else ""),ui._expand.bind(i),ui.expanded==i)
        if ui.expanded!=i:continue
        if row[1]!="":ui._text(ui.list,row[1],22)
        for k in row[2]:
            var task:String=TASKS.get(k,k.replace("visit","Посети · ").replace("own","Купи · "))
            if d.claimed.has(k):ui._text(ui.list,"✓ "+task,21)
            elif d.done.has(k):ui._button(ui.list,"Награда · "+task,ui._registry.bind("claim",k),true)
            else:ui._button(ui.list,task+" ›",ui._guide.bind(k))

static func show(ui):
    var s=ui.story
    var reg=s.registry
    var d:Dictionary=reg.data
    var a:Dictionary=d.active
    var page:String=ui.page
    var empty:bool=s.business.needs_shell
    var list=ui.list
    if page!="site":
        var back:String="park" if page in ["plates","boxes","inspect","history"] else ("market" if page=="special" else "town")
        if d.jail=="":ui._head("‹ Назад",back)
        ui._card(Rect2(15,100,610,735),TITLES[page])
        ui.sheet.get_parent().set_meta("stretch",735)
        list=ui.list
        if ui.result!="":ui._text(list,ui.result,22).modulate=Color("#ffcc67")
    else:
        page={"Штрафстоянка":"impound","МРЭО":"registry","Тюрьма":"jail","Мои гаражи":"boxes"}[ui.site_id]
    if page=="jail":
        if d.jail=="":ui._text(list,"Сроков отбыто · %d. Сейчас приговора нет."%d.years,24)
        else:
            ui._text(list,"Приговор · "+d.jail+"\nЗаключение на один год. Возраст %d → %d."%[s.player.age,s.player.age+1],26)
            if d.jail.begins_with("Наезд"):ui._text(list,"Авто в МРЭО. На выкуп будет 15 суток после освобождения.",22)
            ui._button(list,"Отбыть наказание",ui._registry.bind("release"),true)
        return
    if page=="messages":
        ui._text(list,"Продано авто %d · утилизировано %d · лет в заключении %d"%[d.sales,d.lost,d.years],22)
        ui._button(list,"МРЭО · штрафстоянка",ui.go.bind("impound"))
        if d.mail.is_empty():ui._text(list,"Новых писем нет",22)
        for line in d.mail:ui._text(list,line,23)
        return
    if page=="history":
        for row in d.sold:
            ui._text(list,"№%d · %s · %s\nДень %d · %s"%[row.id,s.Fleet.NAMES[row.model],row.plate,row.date,row.buyer],23)
        if d.sold.is_empty():ui._text(list,"Здесь будут твои сделки",22)
        return
    if page=="impound":
        ui._text(list,"Ущерб городу · %d / %s"%[d.fine,ui.hud.Metal.amount(s.registry.DAMAGE_LIMIT)],23)
        if d.fine>0:ui._button(list,"Погасить ущерб · %d ₽"%d.fine,ui._registry.bind("pay"))
        ui._text(list,"Эвакуация 500 ₽ · хранение 100 ₽ в сутки. Через 15 суток машину утилизируют, номер вернут.",21)
        for row in d.cars:
            if row.deadline==0:continue
            ui._text(list,"%s · %s · №%d\n%s · штраф %d ₽\nДо утилизации %d сут. · день %d"%[s.Fleet.NAMES[row.model],row.plate,row.id,row.reason,row.fee,row.deadline-s.economy.day(),row.deadline],23)
            ui._button(list,"Выкупить и выбрать авто · %d ₽"%reg.cost(s,row),ui._registry.bind("redeem",row.id),true)
        ui._button(list,"Мой автопарк",ui.go.bind("park"))
        return
    if page=="boxes":
        for i in 4:
            if i>=d.boxes:
                ui._button(list,"Купить бокс №%d · %d ₽"%[i+1,reg.BOXES[i]],ui._registry.bind("box",i),i==d.boxes).disabled=i!=d.boxes
            elif reg.parked(i+1):
                for row in d.cars:
                    if row.box==i+1:ui._button(list,"Вывести · №%d · %s"%[i+1,s.Fleet.NAMES[row.model]],ui._registry.bind("select",row.id),true)
            else:ui._button(list,"Поставить в бокс №%d"%(i+1),ui._registry.bind("store",i+1)).disabled=empty
        ui._button(list,"Мой автопарк",ui.go.bind("park"))
        return
    if page in ["plates","special"]:
        if page=="special" and not reg.special(s):
            ui._text(list,"Лавка закрыта. Купи рынок и улучши его до второго уровня.",23)
            ui._button(list,"Бизнес",ui.go.bind("business"))
            return
        ui._text(list,"Прокруток %d · потрачено %d V и %d ₽\nДоход от номеров %d ₽"%[d.spin,d.tokens,d.spending,d.earned],20)
        if d.plates.is_empty():ui._text(list,"Нет свободных номеров. Сними установленный или сохрани результат прокрутки.",22)
        for p in d.plates:
            ui._text(list,p+"  ·  "+reg.CLASSES[reg.rarity(p)],26)
            if page=="special":ui._button(list,"Продать · %d ₽"%reg.price(p),ui._registry.bind("sell_plate",p))
            elif not empty:ui._button(list,"Установить",ui._registry.bind("install",p))
        ui._button(list,"В МРЭО",ui.go.bind("registry"))
        if page=="plates":ui._button(list,"Особая лавка",ui.go.bind("special"))
        return
    if page=="registry":
        if empty or not a.issued:
            _registry_links(ui,list,d)
            if empty:
                ui._button(list,"Выбрать машину",ui.go.bind("park"))
                return
            ui._text(list,"%s · №%d · Без номера"%[s.Fleet.NAMES[s.fleet.model],a.id],24)
            ui._text(list,"Регион %s · %s. До переезда открыт один регион."%[d.region,s.Regions.title(d.region)],20)
            ui._button(list,"Поставить на учёт · бесплатно",ui._registry.bind("issue"),true)
            return
        var pending:bool=a.candidate!=""
        var number:String=a.candidate if pending else a.plate
        var current:String=a.plate if a.plate!="" else "Без номера"
        ui._text(list,"%s  ·  На машине — %s"%[s.Fleet.NAMES[s.fleet.model],current],22)
        if number!="":_number(ui,list,number)
        if pending:
            ui._button(list,"Забрать номер · "+reg.CLASSES[reg.rarity(number)],ui._registry.bind("accept"),true)
        if pending or a.plate!="":
            var actions:=_row(list)
            if pending:
                _option(ui,actions,"Сохранить в коллекцию",ui._registry.bind("save")).name="SaveCandidate"
            if a.plate!="":
                _option(ui,actions,"Снять в коллекцию",ui._registry.bind("remove")).name="RemovePlate"
        var mode:String=ui.roll_mode if number!="" else "all"
        var modes:=_row(list)
        for key in ["letters","digits","all"]:
            var label:String={"letters":"Буквы","digits":"Цифры","all":"Весь номер"}[key]
            var choice:=_option(ui,modes,label,ui._choose_roll.bind(key),mode==key)
            choice.disabled=number=="" and key!="all"
        if d.free==0:
            var currency:=_row(list)
            for k in ["V","R"]:
                _option(ui,currency,"1 V" if k=="V" else "3 000 ₽",ui._pay_mode.bind(k),ui.pay==k)
        var cost:String="бесплатно" if d.free>0 else ("1 V" if ui.pay=="V" else "3 000 ₽")
        if pending:ui._text(list,"Новая попытка заменит несохранённый номер.",19)
        var spin:=("Крутить ещё" if pending else "Крутить")+" · "+cost
        ui._button(list,spin,ui._registry.bind(mode,ui.pay),true).name="SpinPlate"
        _registry_links(ui,list,d)
        ui._text(list,"Регион %s · %s. До переезда открыт один регион."%[d.region,s.Regions.title(d.region)],20)
        ui._text(list,"Выпадение равновероятно среди свободных сочетаний. 12 букв, цифры 001–999.",20)
        return
    if not empty:
        ui._text(list,"№%d · %s · %s\n%s  ·  %d%%  ·  %.1f км"%[a.id,s.Fleet.NAMES[s.fleet.model],a.plate if a.plate!="" else "Без номера",a.origin,s.car_condition(),a.meters/1000.],24)
        if page=="inspect":
            var preview:=Control.new()
            preview.custom_minimum_size=Vector2(560,300)
            list.add_child(preview)
            s.Fleet.preview(preview,s.fleet.model,s)
            var vp=preview.get_child(0).get_child(0)
            vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
            var vehicle=vp.get_child(0)
            preload("res://world/civic.gd").plates(vehicle,a.plate)
            for i in 2:
                ui._text(list,["Поворот","Приближение"][i],21)
                var slider:=HSlider.new()
                slider.custom_minimum_size.y=60
                slider.max_value=360 if i==0 else 100
                if i==0:slider.value_changed.connect(func(value):vehicle.rotation.y=deg_to_rad(value))
                else:slider.value_changed.connect(func(value):vp.get_camera_3d().size=2.45-value*.018)
                list.add_child(slider)
            return
        ui._button(list,"К сборке · %d / 11"%s.installed_total(),ui.go.bind("garage"),true)
        ui._button(list,"Показать на карте",ui._locate.bind(s.chassis.global_position))
        ui._button(list,"Осмотреть",ui.go.bind("inspect"))
        if s.fleet.credited:ui._button(list,"Оставить в городе · освободить двор",ui._registry.bind("park"))
    else:ui._button(list,"Начать новую сборку",ui.go.bind("garage"),true)
    for row in d.cars:
        ui._text(list,"№%d · %s · %s"%[row.id,s.Fleet.NAMES[row.model],row.plate],23)
        if row.deadline!=0:ui._button(list,"На штрафстоянке",ui.go.bind("impound"))
        else:
            ui._button(list,"Выбрать · "+("гараж №%d"%row.box if row.box else "в городе"),ui._registry.bind("select",row.id))
            if not row.box:
                var p=row.state.position
                ui._button(list,"Показать",ui._locate.bind(Vector3(p[0],p[1],p[2])))
    for item in [["registry","МРЭО"],["plates","Мои номера"],["boxes","Мои гаражи"],["history","История продаж"],["messages","Письма и события"]]:
        ui._button(list,item[1],ui.go.bind(item[0]))

static func _row(list:Control) -> HBoxContainer:
    var row:=HBoxContainer.new()
    row.add_theme_constant_override("separation",8)
    list.add_child(row)
    return row

static func _option(ui,row:HBoxContainer,title:String,action:Callable,selected:=false) -> Button:
    var button:Button=ui._button(row,title,action,selected)
    button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    button.add_theme_font_size_override("font_size",20)
    return button

static func _registry_links(ui,list:Control,d:Dictionary) -> void:
    var links:=_row(list)
    _option(ui,links,"Штрафстоянка · %d ₽"%d.fine,ui.go.bind("impound"))
    _option(ui,links,"Коллекция · %d"%d.plates.size(),ui.go.bind("plates"))

static func _number(ui,list,number:String) -> void:
    var rack:=HBoxContainer.new()
    list.add_child(rack)
    rack.custom_minimum_size.y=124
    var turns=ui.roll_mode
    for i in 7:
        var digit:=i in [1,2,3]
        var cell:=PanelContainer.new()
        rack.add_child(cell)
        cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        if i==6:cell.size_flags_stretch_ratio=1.75
        var face:=StyleBoxFlat.new()
        face.bg_color=Color("#ece6d8")
        face.set_corner_radius_all(8)
        face.set_border_width_all(3)
        face.border_color=Color("#ae9977")
        cell.add_theme_stylebox_override("panel",face)
        var label:=Label.new()
        label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        label.add_theme_font_override("font",ui.Studio.TYPE)
        label.add_theme_font_size_override("font_size",34 if i==6 else (56 if digit else 44))
        label.add_theme_color_override("font_color",Color("#161620"))
        cell.add_child(label)
        label.text=number.substr(6) if i==6 else number[i]
        if i==6 or not ui.rolling or (turns=="digits" and not digit) or (turns=="letters" and digit):continue
        var roll:=label.create_tween()
        var choices:String="0123456789" if digit else ui.story.registry.LETTERS
        for n in 6+i*2:
            roll.tween_callback(label.set.bind("text",choices[(i+n)%choices.length()]))
            roll.tween_property(label,"scale:y",.6,.03)
            roll.tween_property(label,"scale:y",1.,.04)
        roll.tween_callback(label.set.bind("text",number[i]))
        roll.tween_callback(ui.story.sound_requested.emit.bind("fit"))
    ui.rolling=false
