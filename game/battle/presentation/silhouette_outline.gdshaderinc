// 沿当前可见图像的四邻向外描一圈。距离取像素视口的一像素，跟随镜头和精灵缩放。
uniform vec4 outline_ink : source_color = vec4(0.0, 0.0, 0.0, 0.72);

// 在 fragment 内展开四邻采样，兼容空渲染器对内建 TEXTURE 的绑定。
#define EDGE_SAMPLE(step_uv, lo, hi) texture(TEXTURE, clamp(UV + (step_uv), (lo), (hi))).a
#define EDGE_COVERAGE(lo, hi) max(max(EDGE_SAMPLE(-dFdx(UV), lo, hi), EDGE_SAMPLE(dFdx(UV), lo, hi)), max(EDGE_SAMPLE(-dFdy(UV), lo, hi), EDGE_SAMPLE(dFdy(UV), lo, hi)))

vec4 outline_silhouette(float adjacent, float body_alpha, vec4 surface) {
	if (body_alpha >= 1.0) {
		return surface;
	}
	// 只用从当前像素到邻居增加的覆盖量。原图和晶光在前，半透明边缘仍能平滑衔接。
	float edge = smoothstep(0.12, 0.75, adjacent - body_alpha);
	float ink_alpha = edge * outline_ink.a * (1.0 - surface.a);
	float alpha = surface.a + ink_alpha;
	return vec4((surface.rgb * surface.a + outline_ink.rgb * ink_alpha) / max(alpha, 0.0001), alpha);
}
