shader_type sky;
uniform float daylight = 1.0;
uniform float dusk = 0.0;
void sky() {
    float height = clamp(EYEDIR.y, 0.0, 1.0);
    vec3 day = mix(vec3(0.70, 0.85, 0.89), vec3(0.065, 0.43, 0.78), pow(height, 0.45));
    COLOR = mix(mix(vec3(0.03,0.04,0.12), day, daylight), mix(vec3(1.0,0.47,0.21),day,height),dusk);
}
