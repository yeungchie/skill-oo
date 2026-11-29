# 第 6 章 面积与质心的稳定计算

[返回目录](README.md) ｜ [上一章：区域布尔流水线](05-boolean-pipeline.md) ｜ [下一章：路径描边](07-path-stroke.md)

![鞋带公式把多边形拆成有向三角形](img/shoelace.svg)

*图 6.1 鞋带公式把多边形拆成有向三角形。*

**本章目标**：在大坐标下稳定地算面积与质心；学完能解释「公式对、答案错」的原因，并知道平移与补偿求和各自解决什么。

**上一章留下**：布尔结果已经是一组规范化的多边形，可能带 keyhole 切割线。

**这一章要用**：第 4 章的方向与 keyhole——面积的符号表示方向，切割线在面积里自动抵消。

**教学函数与库接口**

| 教学函数 | 库里的等价接口 | 差别 |
| --- | --- | --- |
| `_ShoelaceRaw` | `Polygon->area` | 库版先平移到首点再累加，单多边形不做补偿求和 |
| `_ShoelaceStable` | `Polygon->area` | 教学版多了补偿；库内单多边形只平移，`Region` 才对成员做补偿求和 |
| `_CentroidOf` | `Polygon->centroid` | 库版只平移，不做补偿 |

## 6.1 问题：公式对，答案错

多边形面积有现成公式，写出来只有几行。但把坐标换成 `1e9` 附近再算，结果可能离谱——不是公式错，是浮点抵消。

先看一个极端例子：底边 1000、高 0.001 的细长三角形，整体平移到 `(1e9, 1e9)`。真实面积是 0.5，下面三种算法给出完全不同的答案。

## 6.2 鞋带公式

把多边形看成以原点为顶点的一圈有向三角形：

```text
2A = Σ (x_i * y_{i+1} - x_{i+1} * y_i)
```

每个三角形带符号，逆时针为正、顺时针为负，正好抵消出多边形的净面积。符号就是方向（第 4 章）。

```lisp
; 可运行
procedure(_ShoelaceRaw(l_pts "l")  ; -> float
    ; 逐边累加有向面积，最后除以 2
    let((sum n)
        sum = 0.0
        n = length(l_pts)
        for(i 0 n - 1
            let((p1 p2 j)
                p1 = nth(i l_pts)
                j = if(i == n - 1 0 i + 1)
                p2 = nth(j l_pts)
                sum = sum + p1->x() * p2->y() - p2->x() * p1->y()
            )
        )
        sum / 2.0
    )
)
```

用一个细长三角形试一下：

```lisp
; 可运行
thin = list(ycGeom::Point(1e9:1e9)
    ycGeom::Point(1e9 + 1000:1e9)
    ycGeom::Point(1e9:1e9 + 0.001))

_ShoelaceRaw(thin)   ; => 0.0
```

正确答案约 0.5，朴素公式给出 `0.0`。原因：每项乘积约 `1e18`，而最终结果只有 `1e0` 量级；双精度在 `1e18` 处的间隔约 128，正负项抵消后低位全被舍掉，面积直接消失。

## 6.3 第一招：平移参考点

公式对整体平移不变。先把所有坐标减去同一个参考点（通常取第一个顶点），再套公式：

```text
x' = x - x0,  y' = y - y0
2A = Σ (x'_i * y'_{i+1} - x'_{i+1} * y'_i)
```

平移后，乘积的量级从「坐标平方」降到「尺寸平方」，抵消不再发生（图 6.2）。下一节的最终实现会先减参考点，再做累加；同一组输入的朴素结果是 `0.0`，平移后是 `0.5000234`，与库一致。

![平移把乘积量级降下来，抵消不再发生](img/shift-origin.svg)

*图 6.2 平移把乘积量级降下来，抵消不再发生。*

注意它不是 `0.5`：点 `(1e9, 1e9 + 0.001)` 本身就存不下精确的 `0.001`，输入已经有约 `4.7e-5` 的相对误差。**平移能消除计算误差，消除不了输入表示误差。**

## 6.4 第二招：补偿求和

即使平移了，累加大量同号项仍会丢小数（图 6.3）。Kahan–Babuška–Neumaier 求和把每步的舍入误差单独记下来，最后补回去（伪代码）：

```text
t = sum + term
if |sum| >= |term|: comp += (sum - t) + term
else:               comp += (term - t) + sum
sum = t
结果 = sum + comp
```

普通 Kahan 在 `|sum| < |term|` 时补偿项会算错；Neumaier 用两支分别处理「大数先加」与「小数先加」，所以更稳。

![补偿项记下每步舍入误差，最后补回](img/compensation.svg)

*图 6.3 补偿项记下每步舍入误差，最后补回。*

这是教学版的最终实现：先减参考点，再用补偿累加。库内的单多边形面积与质心只做平移；补偿求和用在 `Polygon->perimeter` 与 `Region` 的成员求和上。这里的例子平移后已经足够，所以库内结果与教学版一致。

```lisp
; 可运行
procedure(_ShoelaceStable(l_pts "l")  ; -> float
    let((x0 y0 sum comp n p1 p2 j tt term)
        x0 = car(l_pts)->x()                  ; 参考点：第一个顶点
        y0 = car(l_pts)->y()
        sum = 0.0
        comp = 0.0                             ; 补偿项
        n = length(l_pts)
        for(i 0 n - 1
            p1 = nth(i l_pts)
            j = if(i == n - 1 0 i + 1)
            p2 = nth(j l_pts)
            ; 平移后的有向三角形面积（两倍）
            term = (p1->x() - x0) * (p2->y() - y0)
                - (p2->x() - x0) * (p1->y() - y0)
            ; 补偿累加：把这一步的舍入误差记进 comp
            ; 大数先加用 sum 侧残差，小数先加用 term 侧残差，避免小项被吃掉
            tt = sum + term
            if(abs(sum) >= abs(term)
                comp = comp + ((sum - tt) + term)
                comp = comp + ((term - tt) + sum)
            )
            sum = tt
        )
        (sum + comp) / 2.0
    )
)
```

`0.5000234` 不是算法误差，而是 6.3 节说的输入表示误差——点 `(1e9, 1e9 + 0.001)` 存不下精确的 `0.001`。

最终实现的结果：

```lisp
; 可运行
_ShoelaceStable(thin)             ; => 0.5000234
ycGeom::Polygon(thin)->area()     ; => 0.5000234
```

顶点上千、坐标跨度大时，补偿求和的收益才明显；三五个顶点时，平移通常已经够用。

## 6.5 质心

质心公式是面积的加权版：

```text
Cx = (1 / (6A)) * Σ (x_i + x_{i+1}) * cross_i
Cy = (1 / (6A)) * Σ (y_i + y_{i+1}) * cross_i
cross_i = x_i * y_{i+1} - x_{i+1} * y_i
```

这是面积的一阶矩：把每个有向三角形的面积乘上它的 x/y 中心，再除以总面积。`cross_i` 是两倍有向面积，所以分母是 `6A = 3 * (2A)`。

同样要平移；`6A = 3 * (2A)`，所以除数是 `3 * a2`：

```lisp
; 可运行
procedure(_CentroidOf(l_pts "l")  ; -> Point
    let((x0 y0 a2 cx cy n a b cross)
        x0 = car(l_pts)->x()
        y0 = car(l_pts)->y()
        n = length(l_pts)
        a2 = 0.0
        cx = 0.0
        cy = 0.0
        for(i 0 n - 1
            ; 相邻两点与参考点组成的有向三角形
            a = nth(i l_pts)
            b = nth(if(i == n - 1 0 i + 1) l_pts)
            cross = (a->x() - x0) * (b->y() - y0)
                - (b->x() - x0) * (a->y() - y0)
            ; 面积累加与一阶矩累加共用同一个 cross
            a2 = a2 + cross
            cx = cx + ((a->x() - x0) + (b->x() - x0)) * cross
            cy = cy + ((a->y() - y0) + (b->y() - y0)) * cross
        )
        ycGeom::Point(list(
            x0 + cx / (3.0 * a2)
            y0 + cy / (3.0 * a2)))
    )
)
```

验算两个质心（图 6.4）：

```lisp
; 可运行
square = list(ycGeom::Point(0:0) ycGeom::Point(4:0)
    ycGeom::Point(4:4) ycGeom::Point(0:4))
_CentroidOf(square)->toSkill()    ; => (2.0 2.0)

bigSquare = list(ycGeom::Point(1000000:1000000)
    ycGeom::Point(1000010.5:1000000)
    ycGeom::Point(1000010.5:1000010.5)
    ycGeom::Point(1000000:1000010.5))
c = _CentroidOf(bigSquare)
sprintf(nil "%.17g" c->x())       ; => "1000005.25"
sprintf(nil "%.17g" c->y())       ; => "1000005.25"
```

![质心公式与面积共用 cross，除数是 3·a2](img/centroid.svg)

*图 6.4 质心公式与面积共用 cross，除数是 3·a2。*

**打印陷阱**：`%A` 对浮点数只保留有限有效位，直接 `printf("%A" c->x())` 会显示成 `1000005.0`，看起来像算错了。核验大坐标结果时用 `%.17g`。

```lisp
; 可运行
printf("%A\n" 1000005.25)                 ; 显示 1000005.0
sprintf(nil "%.17g" 1000005.25)           ; => "1000005.25"
```

## 6.6 面积与周长的口径

keyhole 多边形的切割线在点列里出现两次、方向相反：

- **面积**：两次贡献符号相反，正好抵消，所以公式不用特殊处理；
- **周长**：默认扣除切割线（真实边界才有意义），`?includeSeams t` 时按完整点列计算。

```lisp
; 可运行
outer = ycGeom::Polygon('((0 0) (10 0) (10 10) (0 10)))
hole = ycGeom::Polygon('((3 3) (7 3) (7 7) (3 7)))
holeRing = car(ycGeom::Region(list(outer))->not(ycGeom::Region(list(hole)))->polygons())

holeRing->area()                       ; => 84.0
holeRing->perimeter()                  ; => 56.0
holeRing->perimeter(?includeSeams t)   ; => 62.0
```

## 6.7 本章未展开的部分

| 省略内容 | 为什么省略 | 想深挖 |
| --- | --- | --- |
| Kahan 与 Neumaier 的误差界证明 | 超出教程范围 | 数值分析资料 |
| 更高阶补偿求和 | 日常几何不需要 | 数值分析资料 |
| 大坐标输入误差的建模 | 第 6.3 节已给结论 | [第 1 章](01-tolerance-and-grid.md) |
| 零面积与退化多边形 | 库会抛出 `ycException::ValueError` | [API 手册](../README.md#ycgeompolygon-function-class) |

## 6.8 边界与常见误解

- **零面积。** 质心公式要除以面积；退化多边形没有质心，库会抛出 `ycException::ValueError`。
- **补偿求和不是万能药。** 它只处理求和误差；输入表示误差、乘积本身的大数抵消要靠平移解决。
- **参考点怎么选。** 取第一个顶点最简单；取包围盒中心有时更稳。两者都不改变结果，只影响误差。
- **比较面积也要带容差。** 两个形状面积「相等」通常意味着相对误差足够小，不是逐位相等。

## 小结

- 鞋带公式的符号就是方向，面积要平移参考点再算。
- 补偿求和把每步舍入误差留下来，最后补回。
- 质心公式与面积共享同一套 `cross`，除数是 `3 * a2`。
- 大坐标结果用 `%.17g` 打印，别被 `%A` 的显示精度误导。

下一章把线加粗：给定中心线和宽度，构造出描边区域，再从区域逆推回路径。

## 自检

1. 为什么鞋带公式在 `1e9` 附近会给出 0？
2. 平移参考点能消除输入表示误差吗？
3. 质心公式的分母为什么是 `3 * a2`？

<details><summary>参考答案</summary>

1. 每项乘积约 `1e18`，双精度在该量级的间隔约 128；正负抵消后低位全被舍掉。
2. 不能；它只消除计算误差，输入本身的表示误差还在。
3. `a2 = 2A`，质心的分母是 `6A = 3 * (2A)`。

</details>

[返回目录](README.md) ｜ [下一章](07-path-stroke.md)
