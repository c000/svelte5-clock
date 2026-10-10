<script lang="ts">
    // 0時からの経過分（1分単位）。rAF で毎フレーム計算するが、
    // 同じ値の代入では $state は変化しないので、針の描き直しは1分に1回だけ
    const minuteOfDay = () => {
        const d = new Date();
        return d.getHours() * 60 + d.getMinutes();
    };
    let minutes = $state(minuteOfDay());

    // SSR・プリレンダーでは時刻が閲覧時と違うので、針はハイドレーション後（$effect 実行後）に出す
    let hydrated = $state(false);

    $effect(() => {
        hydrated = true;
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

    // 目盛り：最小5分。長さで階層を表す（6時間 > 1時間 > 30分 > 15分 > 5分）。
    // 1時間・6時間の目盛りは針の先端と同じ幅にして、針が重なったときに一致を見やすくする。
    // 30分以下の補助目盛りは細くする
    const SCALE_R = 28.4;
    const MAIN_W = 0.5;
    const SUB_W = 0.1;
    const tickLen = (i: number) =>
        i % 72 === 0 ? 4.2 : i % 12 === 0 ? 3 : i % 6 === 0 ? 1.8 : i % 3 === 0 ? 1.4 : 1;
    const tickPath = (filter: (i: number) => boolean) =>
        Array.from({ length: 24 * 12 }, (_, i) => i)
            .filter(filter)
            .map((i) => `M${polar(SCALE_R, i * 1.25)} L${polar(SCALE_R - tickLen(i), i * 1.25)}`)
            .join(' ');
    const subTicks = tickPath((i) => i % 12 !== 0);
    const mainTicks = tickPath((i) => i % 12 === 0);

    // 針：根元から半径18まで細り、その先は目盛りと同じ幅 MAIN_W のまっすぐな棒。
    // 先端は頂角60°でとがらせ、最も短い5分の目盛りの内端にちょうど触れるところまで届かせる
    const h = MAIN_W / 2;
    const NEEDLE_TIP = round(SCALE_R - tickLen(1) + 0.0);
    const NEEDLE_SHAFT = round(NEEDLE_TIP - h / Math.tan((30 * Math.PI) / 180));
    const needle = `M0.45,0 L${h},-18 L${h},-${NEEDLE_SHAFT} L0,-${NEEDLE_TIP} L-${h},-${NEEDLE_SHAFT} L-${h},-18 L-0.45,0 Z`;

    // 夜間帯（18時〜6時）：二重の弧の間を斜線で埋める
    // 6時間の目盛り（内端は半径24.2）から1空けて内側に置く
    const BAND_IN = 22;
    const BAND_OUT = 23.2;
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

            <!-- 針の影：文字盤から少し浮いている -->
            <filter id="shadow" x="-50%" y="-50%" width="200%" height="200%">
                <feDropShadow dx="0.3" dy="0.5" stdDeviation="0.35" flood-color="#000" flood-opacity="0.6" />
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
            <path d={subTicks} stroke-width={SUB_W} />
            <path d={mainTicks} stroke-width={MAIN_W} />
            <path d={nightBand} stroke-width={SUB_W} opacity="0.7" />
        </g>

        <!--
            針：電車の速度計にならい、まっすぐな細い棒。尾は出さない。
            根元はカバーガラスの黒い塗装の下に隠れる
        -->
        {#if hydrated}
            <g filter="url(#shadow)">
                <path
                    transform="rotate({hourAngle})"
                    d={needle}
                    fill="url(#needle)"
                />
            </g>
        {/if}

        <!--
            カバーガラス：電車の速度計のように、中央は裏から黒く塗って針の軸を隠す。
            塗装はガラス面にあるので、影は落とさず平らな黒にする。映り込みはその上に重なる
        -->
        <circle r="5.5" fill="#050505" />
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
