<!--
	四隅のサブ計器。メインと同じ構成（文字盤・印刷された目盛り・厚みのある平板の針・前面ガラスの黒い塗装）を
	半径 r に縮めて描く。SVG の中に置き、影のフィルタ #shadow / #paintShadow は親の defs にあるメインと共通のものを使う
-->
<script lang="ts">
	import PanelShadow from '#lib/PanelShadow.svelte';
	import { PAINT_SHADOW } from '#lib/shadow.js';

	interface Tick {
		/** 真上を0°として時計回りの角度 */
		deg: number;
		major: boolean;
	}

	interface Props {
		cx: number;
		cy: number;
		r: number;
		ticks: Tick[];
		/** 針の角度。null のときは針を描かない（ハイドレーション前など） */
		angle: number | null;
	}

	let { cx, cy, r, ticks, angle }: Props = $props();

	const round = (n: number) => +n.toFixed(3);

	function polar(radius: number, deg: number): string {
		const rad = (deg * Math.PI) / 180;
		return `${round(radius * Math.sin(rad))},${round(-radius * Math.cos(rad))}`;
	}

	// メインと同じく、主目盛りと針の幅をそろえる。
	// サブ計器が主張しすぎないよう、色はメインと同じにして線を細くする
	const MAIN_W = 0.15;
	const SUB_W = 0.06;

	let scaleR = $derived(r * 0.9);
	let majorLen = $derived(r * 0.22);
	let minorLen = $derived(r * 0.12);
	let paintR = $derived(r * 0.2);

	let majorTicks = $derived(
		ticks
			.filter((t) => t.major)
			.map((t) => `M${polar(scaleR, t.deg)} L${polar(scaleR - majorLen, t.deg)}`)
			.join(' ')
	);
	let minorTicks = $derived(
		ticks
			.filter((t) => !t.major)
			.map((t) => `M${polar(scaleR, t.deg)} L${polar(scaleR - minorLen, t.deg)}`)
			.join(' ')
	);

	// 針：主目盛りと同じ幅のまっすぐな棒。先端は頂角60°で、短い目盛りの内端に触れるところまで
	let needle = $derived.by(() => {
		const h = MAIN_W / 2;
		const tip = round(scaleR - minorLen);
		const shaft = round(tip - h / Math.tan((30 * Math.PI) / 180));
		return `M${h},0 L${h},-${shaft} L0,-${tip} L-${h},-${shaft} L-${h},0 Z`;
	});

	// 針の厚み（側面）のずれ。メインより小さくする
	const THICK = { dx: 0, dy: 0.09 };
</script>

<g transform="translate({cx} {cy})">
	<circle {r} fill="#18191a" />

	<g class="print">
		<path d={minorTicks} stroke-width={SUB_W} />
		<path d={majorTicks} stroke-width={MAIN_W} />
	</g>

	<PanelShadow {r} />

	<circle
		cx={PAINT_SHADOW.dx}
		cy={PAINT_SHADOW.dy}
		r={paintR}
		fill="#000"
		opacity="0.6"
		filter="url(#paintShadow)"
	/>

	{#if angle !== null}
		<g filter="url(#shadow)">
			<g transform="translate({THICK.dx} {THICK.dy}) rotate({angle})">
				<path d={needle} fill="#9a9a9a" />
			</g>
			<g transform="rotate({angle})">
				<path d={needle} fill="#f2f2f2" />
			</g>
		</g>
	{/if}

	<circle r={paintR} fill="#050505" />
</g>

<style>
	.print {
		fill: none;
		stroke: #eee;
		stroke-linecap: butt;
	}
</style>
