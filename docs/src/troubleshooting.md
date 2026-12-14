# Troubleshooting and Limitations

- **A gap remains.** Check the row restriction and time, then count distinct
  observed times in that panel. A panel with no observations stays empty.
  `linear` needs a neighbor on each side unless extrapolation is enabled.
- **Code 198.** Check option spelling and combinations. `ties` requires
  `nearest`. Use a nonnegative `power` for `idw`.
- **Code 498.** Check that each group has at most one distinct observed
  value before using `groupwise`. With `"warn"` or `"skip"`, inspect
  `summary.rc` for each variable.
- **Clock changes.** Repeated local times coincide. Use UTC readings to
  retain the distinction between two occurrences of the same hour.
- **Spline endpoints.** A one-second gap is small compared with a modern
  date-time in milliseconds since 1960. Subtract a nearby origin to limit
  cancellation during extrapolation. The following example retains the
  spacing and expresses it in seconds.

```@example
using PanelMipolate, Dates
t = DateTime(2020) .+ Second.(0:5)
x = Dates.value.(t .- first(t)) ./ 1000
y = [missing, 1, 3, missing, 4, missing]
z = mipolate(y, x; method = "spline", epolate = true)
@assert all(!ismissing, z)
z
```

Interpolation is not a statistical model of missingness. Keep the flags
and assess sensitivity to the chosen method when gaps are long.

## Warning messages

### Warnings

| Message | Meaning |
|---|---|
| *v: mipolate failed (…)* | `on_error = "warn"`: variable `v` could not be completed; it is left as it is, and `rc` in the summary holds the error code. |

### Errors (*PanelMipolateError*)

`PanelMipolateError` has the fields `message` and `code`, the code of the corresponding Stata error:

| Code | Cause and remedy |
|---|---|
| 198 | an invalid option: an unknown method, `ties` without `method = "nearest"`, an unknown `ties`, a negative `power`, an unknown `on_error`, a variable listed among the `dimensions`, a `rows` vector of the wrong length, `y` and `x` of different lengths. |
| 111 | a variable or dimension is not in the data. |
| 109 | a variable or the time dimension is not numeric (`Date` and `DateTime` are accepted as time). |
| 110 | `generate` or `flag` would create a variable that exists already; choose another prefix. |
| 498 | `"groupwise"` found different nonmissing values within a panel. |
| 2000 | no row has a nonmissing time (within `rows`). |

### Values that Remain Missing

Values remain missing where a method has nothing to work with: at the ends of a series with `linear`, `cubic` or `spline` without `epolate`; before the first observed time with `forward` and after the last with `backward`; in panels without observed values; in panels with fewer than three observed times with `pchip`; within two observed times of the ends with `cubic`; and with `spline` in panels where only one time is missing (as in `mipolate`). The summary reports them as `remaining`.
