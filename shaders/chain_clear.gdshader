shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back, depth_draw_always;
// Просвечивающее тело: внутренность рисуется раньше оболочки.
#define CLEAR
#include "chain_body.gdshaderinc"
