# How Interpolation Works

The last dimension is time. Each distinct combination of preceding
dimensions defines a panel. Only selected rows with a usable time
contribute. The functions sort for computation and return estimates in
input order. They do not create rows for unrecorded times.

If several observations share a time, their nonmissing values supply a
single mean. The vector function returns that mean at the shared time.
The panel function writes only into gaps, preserving each recorded value.

## Choosing a method

| Method | Estimate and support |
|:--|:--|
| `linear` | Interpolate on the segment between the surrounding observations. |
| `cubic` | Use a cubic through two observed times on each side. |
| `spline` | Use a natural cubic spline within the observed range when more than one time is missing. |
| `pchip` | With at least three observed times, use shape-preserving Hermite polynomials, including the end pieces outside the range. |
| `idw` | Weight all observations by inverse distance to the chosen power. |
| `forward`, `backward` | Carry the preceding or following value toward the gap. |
| `nearest` | Take the closest observation; resolve equal distances with `ties`. |
| `groupwise` | Use the single distinct observed value in the panel. |

For surrounding times ``a < t < b``, linear interpolation gives
``y_a + (y_b-y_a)(t-a)/(b-a)``. Irregular spacing therefore matters.
For inverse distance weighting, the normalized weight of observation
``i`` is proportional to ``|t-t_i|^{-p}``. The default power is 2;
`power = 0` gives equal weights.

With `epolate = true`, `linear`, `cubic`, and `spline` extend the first
and last segments of the completed series as straight lines. This is
different from extending a cubic polynomial. Check the estimated slope
and the distance beyond the last observation before using such estimates.

## Notation

Within one panel, let x₁ < x₂ < … < xₙ be the distinct times (positions) of the rows used and yᵢ the value at xᵢ. A time is *observed* if yᵢ is not missing and *missing* otherwise. For a missing time x, let (x₋, y₋) be the nearest observed time before x and (x₊, y₊) the nearest observed time after x; x₋₂ and x₊₂ are the second nearest ones.

## Repeated Times

Where several rows of a panel share one time, their nonmissing values are averaged, and the average is the value of that time; all these rows receive the same completed value. This is what `mipolate` does, and it makes panels with duplicate times usable without aggregating them first (see [Example 10](worked.md#10.-Repeated-Times)).

## The Methods

A missing time x is filled as follows:

| Method | The value at a missing `x` | Before the first and after the last observed time |
|---|---|---|
| `linear` (default) | y₋ + (x − x₋)(y₊ − y₋)/(x₊ − x₋) | missing |
| `cubic` | the Lagrange cubic through (x₋₂, y₋₂), (x₋, y₋), (x₊, y₊), (x₊₂, y₊₂) | missing |
| `spline` | the natural cubic spline through all observed times (only if a panel has more than one missing time) | missing |
| `pchip` | the piecewise cubic Hermite interpolation through all observed times (at least three) | extrapolated by the end polynomials |
| `idw` | Σ wᵢyᵢ / Σ wᵢ with wᵢ = \|x − xᵢ\|^(−p) over all observed times; p = `power` (default 2) | extrapolated |
| `forward` | y₋ | after the last observed time only |
| `backward` | y₊ | before the first observed time only |
| `nearest` | the value of the nearest observed time; between two equally near, `ties` decides (`after` = y₊, `before` = y₋, `min`, `max`; default their mean) | extrapolated |
| `groupwise` | the only nonmissing value of the panel (an error if there are several) | extrapolated |

**Cubic.** The interpolating cubic is evaluated in Lagrange form; if one of the four points is absent (near the ends of a series), the value stays missing.

**Spline.** The natural cubic spline has second derivatives zero at the first and last observed times; it is computed with the tridiagonal system of Stata's `spline3()` and evaluated only within the observed range. As in `mipolate`, a panel in which only one time is missing is not filled by `spline`.

**Pchip.** The slopes dᵢ at the observed times are the weighted harmonic means of the neighboring secant slopes δᵢ₋₁ and δᵢ when these have the same sign, and zero otherwise (Fritsch and Carlson, 1980; Fritsch and Butland, 1984); the end slopes use the three-point formula with the shape-preserving corrections of Moler (2004). The Hermite polynomial of the interval containing x — the first or the last one beyond the ends — gives the value. The method preserves monotonicity and does not overshoot within the observed range.

**Nearest.** Distances are measured in x; a missing time beyond the ends takes the value of the first or last observed time.

## Extrapolation

With `epolate = true`, linear, cubic and spline results are extrapolated linearly: the values before the first completed time lie on the line through the first two consecutive completed values, those after the last on the line through the last two. The other methods ignore `epolate`, as in Stata: pchip, idw, nearest and groupwise extrapolate by themselves, and forward and backward fill only in their direction.

## Panels and Rows

The `dimensions` name the panel variables followed by the time variable; with one name, the data form a single series. The time variable may be numeric, a `Date` or a `DateTime` (dates in days and date-times in milliseconds since January 1, 1960, as Stata's `%td` and `%tc`). Panels are sorted by the panel variables. A missing ID forms a panel of its own and sorts last. The empty string sorts first. Stata represents a missing string by the empty string, so use the same representation when comparing panel order. For labeled IDs, compare the numeric codes with Stata's codes or the text with Stata's strings. `DateTime` has no time zone. Convert instants to UTC before dropping the zone to compare elapsed times across a daylight-saving change. Rows with a missing time are neither used nor changed, nor are rows outside `rows`.

## The Results

For every variable, `panelmipolate()` counts the rows used (`N`), the missing values among them (`missing`), the filled values (`filled`), the values that remain missing (`remaining`), the share filled (`filled / missing`) and the error code (`rc`, 0 if the variable was completed). The same counts per panel are in `missing` and `filled`. The table `stats` gives, per variable and panel, the number of observations, the mean, the standard deviation, the minimum and the maximum of the original series and of the completed one, and the number of filled values — the table that Stata's `export()` option writes.
