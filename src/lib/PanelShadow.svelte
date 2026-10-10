<!--
	文字盤（半径 r、原点が中心）に落ちる黒いパネルの影。
	パネルの穴を影のずれだけ動かした円の外側が影になり、文字盤の範囲で切り取る。
	光源が真上なので、文字盤の上側に三日月形に落ちる。ぼかしは親の defs の #paintShadow を使う
-->
<script lang="ts">
	import { PANEL_SHADOW } from '#lib/shadow.js';

	let { r }: { r: number } = $props();

	const clipId = $props.id();

	// パネル全体（十分大きな正方形）から、ずらした穴の円をくり抜く
	let d = $derived.by(() => {
		const { dx, dy } = PANEL_SHADOW;
		const big = r * 2;
		return [
			`M${-big},${-big} H${big} V${big} H${-big} Z`,
			`M${dx - r},${dy} a${r},${r} 0 1 0 ${r * 2},0 a${r},${r} 0 1 0 ${-r * 2},0 Z`
		].join(' ');
	});
</script>

<clipPath id={clipId}>
	<circle {r} />
</clipPath>
<g clip-path="url(#{clipId})">
	<path {d} fill="#000" fill-rule="evenodd" opacity="0.6" filter="url(#paintShadow)" />
</g>
