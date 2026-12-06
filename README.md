# IridescentSheer

虹色の光沢を持つ、透ける布の Unity URP 用シェーダーです。

ブラウザで動くサンプル: https://ancho-co.github.io/IridescentSheer/

## 使い方

1. `Shaders/IridescentSheer.shader` を Unity プロジェクトに入れます（URP が必要です）
2. マテリアルを作り、シェーダーに `Custom/IridescentSheer` を選びます
3. 布のメッシュに割り当てます

動作確認: Unity 6000.4.0f1 / URP 17.4

## 描画

- 半透明（乗算済みアルファ、`Blend One OneMinusSrcAlpha`）で、ZWrite はオフです
- 裏面 → 表面の 2 パスで描画します（`SRPDefaultUnlit` と `UniversalForward`）

## パラメータ

| 名前 | 説明 |
| --- | --- |
| `_BaseColor` | 布の色（RGB）と不透明度（A） |
| `_IridStrength` | 虹色の強さ |
| `_IridBands` | 光の帯の本数 |
| `_IridAngle` | 帯の向き（度） |
| `_IridSharpness` | 帯の鋭さ |
| `_IridHueFreq` | 色相を回す量 |
| `_IridHueOffset` | 色相の開始位置 |
| `_HLColor` | ハイライトの外側の色 |
| `_HLIntensity` | ハイライトの強さ |
| `_HLSharpness` | ハイライトの鋭さ（大きいほど光る範囲が狭い） |
| `_HLThreshold` | 白い芯になる境目 |
| `_FixedLightDir` | カメラに固定したライトの向き（ビュー空間） |
| `_FixedLightWeight` | シーンのライト（0）とカメラ固定のライト（1）の比率 |
| `_DotDensity` | ドットの密度 |
| `_DotRadius` | ドットの半径 |
| `_DotGlow` | 光っている部分をドットに分ける強さ |

## ライセンス

[CC0 1.0](LICENSE)（パブリックドメイン相当）です。クレジット表記なしで、改変・再配布・商用利用を含めて自由に使えます。
