<script lang="ts">
    // 0時からの経過分（1分単位）。rAF で毎フレーム計算するが、
    // 同じ値の代入では $state は変化しないので、針の描き直しは1分に1回だけ
    const minuteOfDay = () => {
        const d = new Date();
        return d.getHours() * 60 + d.getMinutes();
    };
    let minutes = $state(minuteOfDay());

    $effect(() => {
        let id: number;
        const frame = () => {
            minutes = minuteOfDay();
            id = requestAnimationFrame(frame);
        };
        id = requestAnimationFrame(frame);
        return () => cancelAnimationFrame(id);
    });

    // 0時を真上にして、1日で1周する
    let hourAngle = $derived(minutes / (24 * 60) * 360);

    const round = (n: number) => +n.toFixed(3);

    // 真上を0°として時計回りの角度 deg、半径 r の座標。dx は半径に直交する方向へのずれ
    function polar(r: number, deg: number, dx = 0): string {
        const rad = (deg * Math.PI) / 180;
        const [sin, cos] = [Math.sin(rad), Math.cos(rad)];
        return `${round(dx * cos + r * sin)},${round(dx * sin - r * cos)}`;
    }

    // 目盛り：最小5分。すべて1本線で、長さだけで階層を表す
    // （6時間 > 1時間 > 30分 > 15分 > 5分）
    const SCALE_R = 28;
    const ticks = Array.from({ length: 24 * 12 }, (_, i) => {
        const len = i % 72 === 0 ? 4 : i % 12 === 0 ? 3 : i % 6 === 0 ? 1.4 : i % 3 === 0 ? 1 : 0.6;
        return `M${polar(SCALE_R, i * 1.25)} L${polar(SCALE_R - len, i * 1.25)}`;
    }).join(' ');

    // 夜間帯（18時〜6時）：二重の弧の間を斜線で埋める
    // 長くした1時間の目盛り（内端は半径24）とぶつからないよう、内側に置く
    const BAND_IN = 21.8;
    const BAND_OUT = 23;
    const nightBand = [
        `M${polar(BAND_IN, 270)} A${BAND_IN},${BAND_IN} 0 0 1 ${polar(BAND_IN, 90)}`,
        `M${polar(BAND_OUT, 270)} A${BAND_OUT},${BAND_OUT} 0 0 1 ${polar(BAND_OUT, 90)}`,
        `M${polar(BAND_IN, 270)} L${polar(BAND_OUT, 270)}`,
        ...Array.from({ length: 60 }, (_, i) => {
            const a = 270 + i * 3;
            return `M${polar(BAND_IN, a)} L${polar(BAND_OUT, a + 3)}`;
        }),
        `M${polar(BAND_IN, 90)} L${polar(BAND_OUT, 90)}`,
    ].join(' ');
</script>

<div class="center">
    <svg viewBox="-32 -32 64 64">
        <defs>
            <!-- ビームの残光：ぼかした線を元の線の下に重ねる -->
            <filter id="glow" x="-50%" y="-50%" width="200%" height="200%">
                <feGaussianBlur in="SourceGraphic" stdDeviation="0.6" result="blur" />
                <feMerge>
                    <feMergeNode in="blur" />
                    <feMergeNode in="blur" />
                    <feMergeNode in="SourceGraphic" />
                </feMerge>
            </filter>
        </defs>
        <!-- ベクタースキャン風：塗りや点は使わず、一定幅の線分だけで描く -->
        <g class="beam" filter="url(#glow)">
            <!-- ベゼルは細いリング1本。文字盤の縁は円を引かず、目盛りの外端の並びで見せる -->
            <circle r="30.5" />
            <path d={ticks} />
            <path d={nightBand} />

            <!--
                針：電車の速度計にならい、まっすぐな細い棒がわずかに細って先端でとがる形。尾は出さない。
                線は軸のキャップ（r=3）の縁で止める
            -->
            <g transform="rotate({hourAngle})">
                <path d="M0.5,-2.958 L0.35,-24 L0,-25.5 L-0.35,-24 L-0.5,-2.958" />
            </g>
            <!-- 軸のキャップ：速度計らしく大きめの丸 -->
            <circle r="3" />
            <circle r="1" />
        </g>
    </svg>
</div>

<style>
:global(body) {
    margin: 0;
}

.center {
    display: flex;
    justify-content: center;
    align-items: center;
    height: 100dvh;
    background: black;
}

svg {
    display: block;
    max-width: 100%;
    max-height: 100dvh;
    width: auto;
    height: auto;
    background: black;
}
.beam {
    fill: none;
    stroke: #2f2;
    stroke-width: 0.25;
    stroke-linecap: round;
    stroke-linejoin: round;
}
</style>
