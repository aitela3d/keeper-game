shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Общий материал игры. Само тело в surface_body: им же пользуются находки.
#include "surface_body.gdshaderinc"
