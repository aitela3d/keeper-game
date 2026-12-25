"""Находки: data/finds.json (обычные, детали, рыба). Странное и предметы истории: docs/secret/data/finds.json, там же и описание."""
import json, os, sys
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = ROOT + '/data/finds.json'; DAY = ['dawn', 'day', 'dusk', 'night']
old = {f['id']: f for f in json.load(open(P))['finds']}
V = [10, 15, 22, 32, 48, 66, 90]; VF = [10, 14, 19.5, 26.5, 37, 47, 59]     # рыба дорожает медленнее: её ускоряют удочка и причал
# id, имя, род, модель, ступень, вес в выборке, кг, во сколько раз ценнее обычного
CARGO = [
 ('barrel', 'Железная бочка', 'f', 'barrel_03', 0, 22, (18, 95), .9), ('cask', 'Дубовый бочонок', 'm', 'wine_barrel_01', 0, 16, (24, 110), 1.0), ('lifebuoy', 'Спасательный круг', 'm', 'lifebuoy', 0, 15, (2.1, 4.8), .7),
 ('crate', 'Дощатый ящик', 'm', 'wooden_crate_01', 0, 18, (12, 60), .8), ('suitcase', 'Чужой чемодан', 'm', 'vintage_suitcase', 0, 10, (4, 19), 1.2), ('canister', 'Красная канистра', 'f', 'metal_jerrycan', 0, 12, (4, 24), .9),
 ('buoy', 'Сорванный буй', 'm', 'ocean_buoy', 0, 7, (160, 340), 2.4), ('lantern', 'Керосиновый фонарь', 'm', 'Lantern_01', 0, 7, (1.4, 3.6), 1.4), ('radio', 'Корабельная рация', 'f', 'vintage_radio_transceiver', 0, 4, (11, 23), 2.4), ('duck', 'Резиновая уточка', 'f', 'rubber_duck_toy', 0, 3, (.3, 1.9), 1.8),
 ('bucket', 'Деревянное ведро', 'n', 'wooden_bucket_01', 1, 15, (1.5, 6), .8), ('tyre', 'Старая шина', 'f', 'old_tyre', 1, 14, (9, 42), .9), ('toolbox', 'Ящик с инструментом', 'm', 'metal_toolbox', 1, 12, (6, 28), 1.1), ('gas', 'Газовый баллон', 'm', 'small_lpg_tank', 1, 12, (10, 38), 1.0), ('stool', 'Табурет', 'm', 'wooden_stool_01', 1, 9, (3, 9), 1.1),
 ('army_crate', 'Армейский ящик', 'm', 'old_military_crate', 2, 14, (20, 85), 1.0), ('clock', 'Каминные часы', 'p', 'mantel_clock_01', 2, 6, (2, 7), 1.7), ('marker', 'Навигационный знак', 'm', 'lateral_sea_marker', 2, 10, (30, 120), 1.1), ('chair', 'Капитанское кресло', 'n', 'chair', 2, 11, (8, 26), 1.0), ('camera', 'Плёночный фотоаппарат', 'm', 'camera', 2, 5, (.6, 1.6), 1.8),
 ('tv', 'Старый телевизор', 'm', 'tv', 3, 13, (12, 34), 1.0), ('chest', 'Морской сундук', 'm', 'treasure_chest', 3, 9, (25, 140), 1.3), ('helm', 'Штурвал', 'm', 'helm', 3, 8, (18, 60), 1.3), ('bell', 'Корабельная рында', 'f', 'bell', 3, 5, (8, 45), 1.9),
 ('anchor', 'Адмиралтейский якорь', 'm', 'anchor', 4, 11, (180, 900), 1.2), ('helmet', 'Водолазный шлем', 'm', 'helmet', 4, 5, (14, 28), 1.8), ('propeller', 'Гребной винт', 'm', 'propeller', 4, 10, (220, 1100), 1.2),
 ('mine', 'Морская мина', 'f', 'mine', 5, 8, (180, 480), 1.5), ('engine', 'Судовой двигатель', 'm', 'engine', 5, 9, (600, 2100), 1.4), ('boat', 'Спасательная шлюпка', 'f', 'boat', 6, 9, (500, 3200), 1.5),
]
# Сменные детали: место, чем меняют (во сколько раз)
PARTS = [
 ('p_spring_s', 'Короткая пружина', 'f', 1, 'h_drive', {'reload': .70, 'range': .88}, 'Заряжается быстрее, но бьёт ближе'), ('p_spring_l', 'Длинная пружина', 'f', 1, 'h_drive', {'range': 1.15, 'reload': 1.25}, 'Бьёт дальше, но заряжается дольше'), ('p_claw', 'Широкая лапа', 'f', 1, 'h_head', {'item_radius': 1.35, 'damage': .80}, 'Цепляет шире, ранит слабее'),
 ('p_piston', 'Тяжёлый поршень', 'm', 2, 'h_drive', {'speed': 1.35, 'reel_factor': 1.10}, 'Гарпун летит быстрее, лебёдка медленнее'), ('p_edge', 'Гранёное жало', 'n', 2, 'h_head', {'damage': 1.30, 'item_radius': .80}, 'Ранит сильнее, цепляет уже'), ('p_striker', 'Облегчённый боёк', 'm', 2, 'r_main', {'r_cycle': .85, 'r_damage': .90}, 'Стреляет чаще, но слабее'),
 ('p_drum', 'Лёгкий барабан', 'm', 3, 'h_drive', {'reel_factor': .85, 'reel_kg_scale': .70}, 'Лёгкое поднимает быстрее, тяжёлое медленнее'), ('p_choke', 'Длинный дульный насадок', 'm', 3, 'r_main', {'r_damage': 1.20, 'r_cycle': 1.15}, 'Сильнее, но реже'), ('p_strap', 'Ремень смотрителя', 'm', 3, 'r_grip', {'r_sway': .70, 'r_cycle': 1.10}, 'Держит ровнее, перезаряжается дольше'),
 ('p_magnet', 'Магнитный наконечник', 'm', 4, 'h_head', {'item_radius': 1.20, 'range': .92}, 'Притягивает железо, но летит ближе'), ('p_feeder', 'Тугая пружина подавателя', 'f', 4, 'r_grip', {'r_reload': .75, 'r_rounds': .80}, 'Быстрее перезарядка, меньше патронов'), ('p_brake', 'Дульный тормоз', 'm', 4, 'r_main', {'r_kick': .5, 'r_damage': .95}, 'Почти не отдаёт, но чуть слабее'),
 ('p_bone', 'Костяной гарпун', 'm', 5, 'h_head', {'damage': 1.45, 'back': 1.3}, 'Ранит намного сильнее, возвращается медленнее'), ('p_weight', 'Латунный противовес', 'm', 5, 'r_grip', {'r_sway': .55, 'r_reload': 1.2}, 'Прицел стоит, перезарядка дольше'), ('p_twin', 'Сдвоенная обойма', 'f', 5, 'r_grip', {'r_rounds': 1.5, 'r_reload': 1.35}, 'Больше патронов, дольше перезарядка'),
]
FISH = [
 ('herring', 'Сельдь', 'f', 0, 22, (.2, .7), .75), ('mackerel', 'Скумбрия', 'f', 0, 20, (.3, 1.6), .85), ('cod', 'Треска', 'f', 0, 16, (2, 14), 1.1), ('flounder', 'Камбала', 'f', 0, 12, (.4, 3), 1.0), ('bass', 'Морской окунь', 'm', 0, 9, (.6, 5), 1.25),
 ('haddock', 'Пикша', 'f', 1, 14, (1, 8), .9), ('garfish', 'Сарган', 'm', 1, 11, (.4, 1.4), 1.0), ('crab', 'Каменный краб', 'm', 1, 10, (.5, 4), 1.05), ('eel', 'Морской угорь', 'm', 1, 7, (3, 40), 1.3),
 ('lumpfish', 'Пинагор', 'm', 2, 12, (1, 6), .9), ('wolffish', 'Зубатка', 'f', 2, 10, (4, 24), 1.05), ('squid', 'Кальмар', 'm', 2, 11, (.5, 12), 1.0), ('ray', 'Скат', 'm', 2, 6, (4, 60), 1.4),
 ('halibut', 'Палтус', 'm', 3, 9, (15, 180), 1.15), ('ling', 'Мольва', 'f', 3, 12, (5, 40), .9), ('monkfish', 'Морской чёрт', 'm', 3, 7, (4, 50), 1.25), ('octopus', 'Осьминог', 'm', 3, 9, (3, 40), 1.05),
 ('sturgeon', 'Осётр', 'm', 4, 8, (20, 250), 1.2), ('chimaera', 'Химера', 'f', 4, 11, (1, 9), .9), ('grenadier', 'Макрурус', 'm', 4, 12, (1, 12), .85), ('tuna', 'Тунец', 'm', 4, 6, (60, 400), 1.5),
 ('opah', 'Опах', 'm', 5, 9, (30, 150), 1.0), ('swordfish', 'Меч-рыба', 'f', 5, 6, (50, 390), 1.4), ('sunfish', 'Луна-рыба', 'f', 6, 7, (80, 400), 1.1), ('oarfish', 'Ремень-рыба', 'f', 6, 5, (20, 180), 1.5),
]
FISH_K = float(json.load(open(ROOT + '/data/balance.json')).get('fishing', {}).get('value_k', 5.0))
out = []
for i, n, g, m, t, w, kg, k in CARGO:
    e = {'id': i, 'name': n, 'g': g, 'model': m, 'group': 'cargo', 'src': 'drift', 'tier': t, 'weight': w, 'kg': list(kg), 'scrap': round(V[t] * k), 'time': DAY}
    for key in ('float', 'lie', 'flat', 'raft', 'sway', 'scale', 'time'):
        if i in old and key in old[i]: e[key] = old[i][key]
    if i in ('cask', 'crate', 'suitcase', 'bucket', 'stool', 'army_crate', 'clock', 'chair', 'chest', 'helm', 'boat', 'tv', 'tyre', 'lifebuoy', 'duck'): e['wood'] = True
    if e['time'] != DAY and i not in ('duck',): e['time'] = DAY
    out.append(e)
for i, n, g, t, slot, mods, text in PARTS:
    out.append({'id': i, 'name': n, 'g': g, 'model': i, 'group': 'parts', 'src': 'drift', 'tier': t, 'weight': 3.2, 'kg': [.4, 6], 'scrap': round(V[t] * 1.6), 'time': DAY, 'raft': True, 'slot': slot, 'mods': mods, 'text': text, **({'needs': 'rifle.barrel'} if slot[0] == 'r' else {})})
for i, n, g, t, w, kg, k in FISH:
    out.append({'id': i, 'name': n, 'g': g, 'model': i, 'group': 'fish', 'src': 'rod', 'tier': t, 'weight': w, 'kg': list(kg), 'scrap': round(VF[t] * k * FISH_K), 'time': DAY})
# Первые часы: новое открывается понемногу. after: сколько улучшений уже куплено.
AFTER = {'buoy': 2, 'duck': 1, 'radio': 5, 'flounder': 5, 'bass': 8, 'bucket': 8, 'tyre': 8, 'toolbox': 9, 'gas': 8, 'stool': 11, 'p_spring_s': 8, 'p_spring_l': 10, 'p_claw': 11, 'haddock': 8, 'garfish': 9, 'crab': 11, 'eel': 12,
         'army_crate': 11, 'clock': 14, 'marker': 12, 'chair': 13, 'camera': 16, 'p_piston': 14, 'p_edge': 16, 'p_striker': 15, 'lumpfish': 11, 'wolffish': 13, 'squid': 14, 'ray': 16}
for e in out:
    if e['id'] in AFTER: e['after'] = AFTER[e['id']]
json.dump({'slots': [{'id': 'h_drive', 'name': 'Гарпун: привод'}, {'id': 'h_head', 'name': 'Гарпун: наконечник'}, {'id': 'r_main', 'name': 'Винтовка: ствол'}, {'id': 'r_grip', 'name': 'Винтовка: приклад и магазин'}], 'finds': out}, open(P, 'w'), ensure_ascii=False, indent=1)
print('обычных', len(CARGO), 'деталей', len(PARTS), 'рыбы', len(FISH), 'всего', len(out))
