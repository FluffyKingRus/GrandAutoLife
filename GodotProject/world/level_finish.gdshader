shader_type spatial;
uniform sampler2D finish_tile : source_color, repeat_enable, filter_linear_mipmap;

// glTF vertex colors are linear. Compatibility lights the scene in sRGB.
void vertex() {
    if (OUTPUT_IS_SRGB) {
        COLOR.rgb = mix(12.92 * COLOR.rgb, 1.055 * pow(COLOR.rgb, vec3(1.0 / 2.4)) - 0.055,
                        greaterThan(COLOR.rgb, vec3(0.0031308)));
    }
}

void fragment() {
    ALBEDO = COLOR.rgb * texture(finish_tile, UV).rgb;
    ROUGHNESS = 0.82;
}
