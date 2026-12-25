"""Странное (20) и предметы истории (10) -> docs/secret/data/finds.json; существа -> docs/secret/data/night.json (числа)."""
import json, os
D = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/data/'
V = [10, 15, 22, 32, 48, 66, 90]; N = ['night']; DN = ['dusk', 'night', 'dawn']; A = ['dawn', 'day', 'dusk', 'night']
S = [
 ('s_mug', 'Кружка ручкой внутрь', 'f', 0, 5, (.3, .6), 1.6, DN), ('s_glove', 'Перчатка на шесть пальцев', 'f', 0, 5, (.1, .4), 1.5, DN), ('s_key', 'Ключ без бороздок', 'm', 0, 3, (.1, .5), 2.0, N),
 ('s_clock', 'Часы на тринадцать часов', 'p', 1, 4, (.4, 3), 1.8, DN), ('s_step', 'Лестница в одну ступень', 'f', 1, 5, (3, 9), 1.5, DN), ('s_book', 'Книга из одной страницы', 'f', 1, 4, (.5, 2), 1.7, N), ('s_stone', 'Сухой камень', 'm', 1, 5, (2, 14), 1.4, A),
 ('s_storm', 'Бутылка с маленьким штормом', 'f', 2, 3, (.6, 1.4), 2.2, N), ('s_phone', 'Трубка, в которой прибой', 'f', 2, 4, (.4, 1.1), 1.8, DN), ('s_kettle', 'Половина чайника', 'f', 2, 5, (.5, 1.2), 1.5, DN), ('s_snow', 'Тёплый снег в банке', 'm', 2, 3, (.4, 1.2), 2.1, A),
 ('s_mirror', 'Зеркало, которое опаздывает', 'n', 3, 3, (2, 8), 2.1, N), ('s_dark', 'Фонарь, который светит темнотой', 'm', 3, 3, (1.5, 4), 2.2, N), ('s_chair', 'Стул с лишней ножкой', 'm', 3, 5, (3, 9), 1.5, DN), ('s_compass', 'Компас, который показывает на тебя', 'm', 3, 4, (.2, .9), 1.9, DN),
 ('s_door', 'Дверь без дома', 'f', 4, 5, (20, 60), 1.7, DN), ('s_window', 'Окно с чужим дождём', 'n', 4, 3, (8, 26), 2.2, N), ('s_fish', 'Незаконченная рыба', 'f', 4, 4, (.5, 30), 1.9, N),
 ('s_water', 'Куб воды', 'm', 5, 4, (100, 1000), 2.0, N), ('s_horizon', 'Свёрнутый горизонт', 'm', 6, 3, (.1, 9), 2.6, DN),
]
H = [('h_duck', 'Уточка с биркой', 'f', (.3, .5)), ('h_dots', 'Письмо из точек', 'n', (.1, .2)), ('h_mug', 'Вторая кружка', 'f', (.3, .5)), ('h_map', 'Карта без берегов', 'f', (.1, .3)), ('h_log', 'Чужой журнал вахт', 'm', (.8, 1.4)),
 ('h_photo', 'Снимок маяка с моря', 'm', (.1, .2)), ('h_plate', 'Знакомая табличка', 'f', (.6, 1.1)), ('h_fan', 'Запасной вентилятор', 'm', (1.2, 2.0)), ('h_button', 'Кнопка от прибора', 'f', (.1, .3)), ('h_now', 'Снимок этой минуты', 'm', (.1, .2))]
out = [{'id': i, 'name': n, 'g': g, 'model': i, 'group': 'strange', 'src': 'drift', 'tier': t, 'weight': w, 'kg': list(kg), 'scrap': round(V[t] * k), 'time': tm, 'raft': True} for i, n, g, t, w, kg, k, tm in S]
AFTER = {'s_mug': 3, 's_glove': 6, 's_key': 9, 's_clock': 8, 's_step': 10, 's_book': 11, 's_stone': 9, 's_storm': 16, 's_phone': 13, 's_kettle': 12, 's_snow': 14}
for e in out:
    if e['id'] in AFTER: e['after'] = AFTER[e['id']]
out += [{'id': i, 'name': n, 'g': g, 'model': i, 'group': 'story', 'src': 'story', 'tier': 0, 'weight': 0, 'kg': list(kg), 'scrap': 60, 'time': A, 'raft': True, 'step': k} for k, (i, n, g, kg) in enumerate(H)]
# Плоское показывается лицом к игроку, большое чуть уменьшено, мелкое увеличено.
SHOW = {'s_mug': [34, 0, 0], 's_glove': [62, 0, 0], 's_key': [62, 0, 0], 's_book': [40, 0, 0], 's_compass': [24, 0, 0], 's_phone': [18, 0, 0], 'h_dots': [66, 0, 0], 'h_map': [62, 0, 0], 'h_log': [55, 0, 0], 'h_photo': [70, 0, 0], 'h_now': [70, 0, 0], 'h_plate': [72, 0, 0], 'h_fan': [66, 0, 0], 'h_button': [50, 0, 0]}
SCALE = {'s_mug': 1.3, 's_key': 1.5, 's_glove': 1.3, 's_storm': 1.25, 's_kettle': 1.5, 's_compass': 1.4, 's_snow': 1.4, 'h_button': 1.8, 'h_mug': 1.5, 'h_photo': 1.4, 'h_now': 1.4, 'h_dots': 1.3, 'h_fan': 1.2, 'h_plate': 1.3, 'h_log': 1.2, 'h_duck': 1.3}
for e in out:
    if e['id'] in SHOW: e['show'] = SHOW[e['id']]
    if e['id'] in SCALE: e['scale'] = SCALE[e['id']]
    if e['id'] == 's_water': e['raft'] = False; e['float'] = -.12
json.dump({'story_hours': [3.0, 5.0, 7.0, 9.0, 11.0, 13.0, 15.0, 17.0, 19.5, 22.0], 'finds': out}, open(D + 'finds.json', 'w'), ensure_ascii=False, indent=1); print(len(S), len(H))
