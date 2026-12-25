shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Материал находок: то же самое, плюс растворение в тумане и намокание.
#define ITEM
#include "surface_body.gdshaderinc"
