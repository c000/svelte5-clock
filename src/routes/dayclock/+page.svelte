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
    // 1時間の目盛りは針の先端と同じ幅にして、針が重なったときに一致を見やすくする。
    // 30分以下の補助目盛りは細くする。6時間（0・6・12・18時）は中央の黒い塗装の縁まで伸ばして十字にし、
    // 目が悪くてもぼやけて残る基準線にする（十字は別の path、CROSS_COLOR）
    const SCALE_R = 28.4;
    // 中央の黒い塗装（前面ガラス）の半径
    const PAINT_R = 5.5;
    const MAIN_W = 0.5;
    const SUB_W = 0.1;
    const tickLen = (i: number) =>
        i % 12 === 0 ? 3 : i % 6 === 0 ? 1.8 : i % 3 === 0 ? 1.4 : 1;
    const tickPath = (filter: (i: number) => boolean) =>
        Array.from({ length: 24 * 12 }, (_, i) => i)
            .filter(filter)
            .map((i) => `M${polar(SCALE_R, i * 1.25)} L${polar(SCALE_R - tickLen(i), i * 1.25)}`)
            .join(' ');
    const subTicks = tickPath((i) => i % 12 !== 0);
    const mainTicks = tickPath((i) => i % 12 === 0);

    // 十字：1時間の目盛りの内端から中央の黒い塗装の縁まで。
    // 白い針と重なっても針が見分けられるよう、目盛りより暗いグレーにする
    const CROSS_COLOR = '#6e6e6e';
    const cross = [0, 90, 180, 270]
        .map((deg) => `M${polar(SCALE_R - tickLen(0), deg)} L${polar(PAINT_R, deg)}`)
        .join(' ');


    // 針：根元から半径18まで細り、その先は目盛りと同じ幅 MAIN_W のまっすぐな棒。
    // 先端は頂角60°でとがらせ、最も短い5分の目盛りの内端にちょうど触れるところまで届かせる
    const h = MAIN_W / 2;
    const NEEDLE_TIP = round(SCALE_R - tickLen(1) + 0.0);
    const NEEDLE_SHAFT = round(NEEDLE_TIP - h / Math.tan((30 * Math.PI) / 180));
    const needle = `M0.45,0 L${h},-18 L${h},-${NEEDLE_SHAFT} L0,-${NEEDLE_TIP} L-${h},-${NEEDLE_SHAFT} L-${h},-18 L-0.45,0 Z`;


    // 針は厚みのある平板。左上からの光で、右下側に板の側面が細く見える。
    // 側面は上面を右下へ少しずらした暗い色の同じ形で表す（ずれは画面上の向きで固定）
    const NEEDLE_THICK = { dx: 0.12, dy: 0.18 };

    // 夜間帯（18時〜6時）：二重の弧の間を斜線で埋める
    // 1時間の目盛り（内端は半径25.4）から少し空けて内側に置く。十字の線は帯を横切る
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

    // 文字盤とカバーガラスの半径
    const GLASS_R = 29.6;
</script>

<div class="center">
    <!-- 余白なし：表示範囲を文字盤の外周ぴったりにする -->
    <svg viewBox="{-GLASS_R} {-GLASS_R} {GLASS_R * 2} {GLASS_R * 2}">
        <defs>
            <!--
                ガラス面の黒い塗装の影：ガラスは針より文字盤から離れているので、
                針の影よりも大きくずれて、ぼけて落ちる
            -->
            <filter id="paintShadow" x="-50%" y="-50%" width="200%" height="200%">
                <feGaussianBlur stdDeviation="0.6" />
            </filter>

            <!-- 針の影：文字盤から少し浮いている -->
            <filter id="shadow" x="-50%" y="-50%" width="200%" height="200%">
                <feDropShadow dx="0.3" dy="0.5" stdDeviation="0.35" flood-color="#000" flood-opacity="0.6" />
            </filter>
        </defs>


        <!-- 平面のパーツの組み合わせ：陰影は左上からの光による針と黒い塗装の影だけ -->
        <!-- 文字盤 -->
        <circle r={GLASS_R} fill="#18191a" />

        <!-- 印刷された目盛りと夜間帯 -->
        <g class="print">
            <path d={subTicks} stroke-width={SUB_W} />
            <path d={mainTicks} stroke-width={MAIN_W} />
            <path d={cross} stroke-width={MAIN_W} stroke={CROSS_COLOR} />
            <path d={nightBand} stroke-width={SUB_W} opacity="0.7" />
        </g>

        <!--
            黒い塗装の影は文字盤に落ちる。針はその上を通るので、針より先に描く。
            針の影（ずれ小）と塗装の影（ずれ大）の差で、塗装が針より手前のガラス面にあることを見せる
        -->
        <circle cx="0.8" cy="1.3" r={PAINT_R} fill="#000" opacity="0.6" filter="url(#paintShadow)" />

        <!--
            針：電車の速度計にならい、まっすぐな細い棒。尾は出さない。
            根元はカバーガラスの黒い塗装の下に隠れる。
            目盛りは文字盤に印刷された平面だが、針は厚みのある平板として、上面と側面の2色で描く
        -->
        {#if hydrated}
            <!-- 影の向きが針と一緒に回らないよう、フィルタは回転の外側にかける -->
            <g filter="url(#shadow)">
                <g transform="translate({NEEDLE_THICK.dx} {NEEDLE_THICK.dy}) rotate({hourAngle})">
                    <path d={needle} fill="#9a9a9a" />
                </g>
                <g transform="rotate({hourAngle})">
                    <path d={needle} fill="#f2f2f2" />
                </g>
            </g>
        {/if}

        <!--
            前面ガラス：電車の速度計のように、中央は裏から黒く塗って針の軸を隠す。
            塗装自体は陰影のない平らな黒。影は上で文字盤に落としている
        -->
        <circle r={PAINT_R} fill="#050505" />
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
