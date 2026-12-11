shader_type canvas_item;

// All three textures use the same camera and crop. The grayscale map identifies
// four wheel slots (1..4) and the original door contours (5).
uniform sampler2D shell : source_color, filter_linear;
uniform sampler2D regions : filter_nearest, repeat_disable;
uniform vec4 wheels;
uniform bool doors;

void fragment() {
    int region = int(round(texture(regions, UV).r * 5.0));
    bool fitted = true;
    if (region == 5) {
        fitted = doors;
    } else if (region >= 1 && region <= 4) {
        fitted = wheels[region - 1] > 0.5;
    }
    COLOR = fitted ? texture(TEXTURE, UV) : texture(shell, UV);
}
