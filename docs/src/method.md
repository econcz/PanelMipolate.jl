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
