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

    // 真上を0°として時計回りの角度 deg、半径 r の座標
    function polar(r: number, deg: number): string {
        const rad = (deg * Math.PI) / 180;
        return `${round(r * Math.sin(rad))},${round(-r * Math.cos(rad))}`;
    }

    // 目盛り：最小5分。長さと太さで階層を表す
    // （6時間 > 1時間 > 30分 > 15分 > 5分）。太さごとに別の path にまとめる
    const SCALE_R = 28;
    const tickPath = (filter: (i: number) => boolean) =>
        Array.from({ length: 24 * 12 }, (_, i) => i)
            .filter(filter)
            .map((i) => {
                const len = i % 72 === 0 ? 4 : i % 12 === 0 ? 3 : i % 6 === 0 ? 1.4 : i % 3 === 0 ? 1 : 0.6;
                return `M${polar(SCALE_R, i * 1.25)} L${polar(SCALE_R - len, i * 1.25)}`;
            })
            .join(' ');
    const minorTicks = tickPath((i) => i % 12 !== 0);
    const hourTicks = tickPath((i) => i % 12 === 0 && i % 72 !== 0);
    const quarterTicks = tickPath((i) => i % 72 === 0);

    // 夜間帯（18時〜6時）：二重の弧の間を斜線で埋める
    // 1時間の目盛り（内端は半径24）とぶつからないよう、内側に置く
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
    <svg viewBox="-33 -33 66 66">
        <defs>
            <!-- ベゼル：金属リング。左上から光が当たる想定で、上が明るく下が暗い -->
            <linearGradient id="bezel" x1="0" y1="0" x2="1" y2="1">
                <stop offset="0" stop-color="#d8d8d8" />
                <stop offset="0.45" stop-color="#8a8a8a" />
                <stop offset="1" stop-color="#2a2a2a" />
            </linearGradient>
            <!-- ベゼルの内側の縁：外周と逆向きの陰影で、段差に見せる -->
            <linearGradient id="bezelInner" x1="0" y1="0" x2="1" y2="1">
                <stop offset="0" stop-color="#1a1a1a" />
                <stop offset="1" stop-color="#9a9a9a" />
            </linearGradient>

            <!-- 文字盤：つや消しの黒。周辺はベゼルの影でわずかに暗くなる -->
            <radialGradient id="dial">
                <stop offset="0" stop-color="#1c1d1f" />
                <stop offset="0.85" stop-color="#151617" />
                <stop offset="1" stop-color="#060606" />
            </radialGradient>

            <!-- 針：白い塗装。軸方向にわずかな陰影 -->
            <linearGradient id="needle" x1="0" y1="0" x2="1" y2="0">
                <stop offset="0" stop-color="#cfcfcf" />
                <stop offset="0.5" stop-color="#ffffff" />
                <stop offset="1" stop-color="#bdbdbd" />
            </linearGradient>

            <!-- 軸のキャップ：ドーム状の黒い樹脂。左上にハイライト -->
            <radialGradient id="hub" cx="0.35" cy="0.3" r="0.75">
                <stop offset="0" stop-color="#6a6a6a" />
                <stop offset="0.4" stop-color="#2a2a2a" />
                <stop offset="1" stop-color="#0a0a0a" />
            </radialGradient>

            <!-- 針とキャップの影：文字盤から少し浮いている -->
            <filter id="shadow" x="-50%" y="-50%" width="200%" height="200%">
                <feDropShadow dx="0.5" dy="0.8" stdDeviation="0.5" flood-color="#000" flood-opacity="0.7" />
            </filter>

            <!-- カバーガラスの映り込み：左上の大きなぼんやりした反射 -->
            <radialGradient id="glass" cx="0.3" cy="0.2" r="0.6">
                <stop offset="0" stop-color="#fff" stop-opacity="0.09" />
                <stop offset="0.6" stop-color="#fff" stop-opacity="0.02" />
                <stop offset="1" stop-color="#fff" stop-opacity="0" />
            </radialGradient>
        </defs>

        <!-- ベゼル -->
        <circle r="32" fill="url(#bezel)" />
        <circle r="30.2" fill="url(#bezelInner)" />

        <!-- 文字盤 -->
        <circle r="29.6" fill="url(#dial)" />

        <!-- 印刷された目盛りと夜間帯 -->
        <g class="print">
            <path d={minorTicks} stroke-width="0.18" />
            <path d={hourTicks} stroke-width="0.45" />
            <path d={quarterTicks} stroke-width="0.7" />
            <path d={nightBand} stroke-width="0.15" opacity="0.6" />
        </g>

        <!--
            針：電車の速度計にならい、まっすぐな細い棒がわずかに細って先端でとがる形。尾は出さない。
            根元はキャップの下に隠れる
        -->
        <g filter="url(#shadow)">
            <path
                transform="rotate({hourAngle})"
                d="M0.55,0 L0.35,-24 L0,-25.5 L-0.35,-24 L-0.55,0 Z"
                fill="url(#needle)"
            />
            <!-- 軸のキャップ：速度計らしく大きめの丸 -->
            <circle r="3" fill="url(#hub)" />
        </g>

        <!-- カバーガラス -->
        <circle r="29.6" fill="url(#glass)" />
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
.print {
    fill: none;
    stroke: #eee;
    stroke-linecap: butt;
}
</style>
