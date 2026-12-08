# FILE: validation/example_evangelical_ces.R
# INPUT:  the cumulative CES (cumulative_2006-2025.dta, public on the Harvard Dataverse)
# OUTPUT: validation/evangelical_ces.md, validation/evangelical_ces.png, validation/evangelical_ces.csv
#
# A second application: how much more Republican do Evangelicals vote than everyone else, and
# how much does the answer depend on who counts as Evangelical? Two-party presidential vote,
# 2008 to 2024, year fixed effects. About 5 minutes on the full file.

library(boundaryrobust)
CES <- Sys.getenv("CES_PATH")   # full path to cumulative_2006-2025.dta
if (!nzchar(CES) || !file.exists(CES))
  stop("Set CES_PATH to the cumulative CES file, for example Sys.setenv(CES_PATH = \"path/to/cumulative_2006-2025.dta\").")
OUT <- if (dir.exists("validation")) "validation" else "."
KEEP <- c("year", "weight_cumulative", "race", "religion", "relig_bornagain", "relig_church",
          "voted_pres_party", "gender", "educ", "age")

## ---- load ----
if (grepl("\\.dta$", CES)) {
  d <- haven::read_dta(CES, col_select = dplyr::any_of(KEEP))
  for (v in intersect(c("race", "religion", "relig_bornagain", "relig_church", "voted_pres_party", "gender", "educ"), names(d)))
    d[[v]] <- as.character(haven::as_factor(d[[v]]))
  d <- as.data.frame(d)
  d$w <- d$weight_cumulative
} else {
  d <- read.csv(CES, stringsAsFactors = FALSE)       # the 5% comparison sample, for a quick test
  d <- d[!d$keep_all, ]
  d$w <- d$w_analysis
}

## ---- sample: two-party presidential voters with religion answered ----
d$rep <- ifelse(d$voted_pres_party == "Republican", 100, ifelse(d$voted_pres_party == "Democratic", 0, NA))
d$use <- d$year %in% c(2008, 2012, 2016, 2020, 2024) & !is.na(d$rep) & !is.na(d$w) & d$w > 0 &
  d$relig_bornagain %in% c("Yes", "No") & !is.na(d$religion) & !is.na(d$race) & !is.na(d$relig_church)

## ---- the border ----
ba     <- d$relig_bornagain %in% "Yes"
white  <- d$race %in% "White"
prot   <- d$religion %in% "Protestant"
cath   <- d$religion %in% "Roman Catholic"
weekly <- d$relig_church %in% c("Once a Week", "More Than Once a Week")
d$core            <- ba & white & prot                          # white born-again Protestants
d$WhiteCatholicBA <- ba & white & cath
d$WhiteOtherBA    <- ba & white & !prot & !cath
d$BlackProtBA     <- ba & d$race %in% "Black" & prot
d$HispProtBA      <- ba & d$race %in% "Hispanic" & prot
d$OtherProtBA     <- ba & !white & !d$race %in% c("Black", "Hispanic") & prot
d$NonwhiteOtherBA <- ba & !white & !prot
d$WhiteProtWeekly <- !ba & white & prot & weekly                # devout, but not born-again
GROUPS <- c("WhiteCatholicBA", "WhiteOtherBA", "BlackProtBA", "HispProtBA", "OtherProtBA",
            "NonwhiteOtherBA", "WhiteProtWeekly")
d$everyone <- TRUE
NAMED <- list("White born-again, any church" = c("WhiteCatholicBA", "WhiteOtherBA"),
              "Born-again Protestants, any race" = c("BlackProtBA", "HispProtBA", "OtherProtBA"),
              "All born-again" = GROUPS[1:6],
              "White Protestants, born-again or weekly" = "WhiteProtWeekly")

## ---- every definition ----
res <- boundary_check(d, outcome = "rep", groups = GROUPS, official = character(0), reference = "everyone",
                      core = "core", fe = "year", weights = "w", subset = "use", named = NAMED,
                      label = "Evangelicals")
s <- summary(res)
print(s)
gg <- group_gaps(res)
fr <- breakdown_frontier(res, ratios = c(0, 0.25, 0.5, 0.75, 1.1, 1.25))
bd <- breakdown(res, criterion = "difference")
print(gg, digits = 3, row.names = FALSE)
print(fr, digits = 3, row.names = FALSE)

## ---- outputs ----
r <- res$results
write.csv(r, file.path(OUT, "evangelical_ces.csv"), row.names = FALSE)
grDevices::png(file.path(OUT, "evangelical_ces.png"), width = 1800, height = 1300, res = 200)
plot(res, main = sprintf("Republican vote gap under %d definitions of Evangelical", nrow(r)),
     ylab = "Evangelicals minus everyone else (points)")
grDevices::dev.off()

f <- function(v) formatC(v, digits = 1, format = "f", flag = "+")
o <- which(r$official)
md <- c("# Second application: who counts as Evangelical? (cumulative CES)", "",
        sprintf("Run %s with boundaryrobust %s. Two-party presidential vote, 2008 to 2024, year fixed effects, %s voters.",
                format(Sys.Date()), packageVersion("boundaryrobust"), format(res$spec$n, big.mark = ",")),
        "The gap is the Republican share among Evangelicals minus the share among everyone else, in percentage points.", "",
        sprintf("- Official definition (white born-again Protestants): %s (SE %.1f).", f(r$gap[o]), r$se[o]),
        sprintf("- All %d definitions: %s to %s.", nrow(r), f(min(r$gap)), f(max(r$gap))),
        sprintf("- Does the border matter? Largest difference from the official definition: %s (SE %.1f), joint p %s.",
                f(res$joint$border$diff), res$joint$border$se, format.pval(res$joint$border$p, eps = 1e-4)),
        sprintf("- Smallest change that differs from the official gap by more than noise: %s.",
                if (is.null(bd)) "none" else sprintf("%s (%.0f%% of the official category moved; gap %s)", bd$change[1], 100 * bd$moved[1], f(bd$gap[1]))),
        "", "## Named definitions", "", "| Definition | Gap | SE | People (weighted, relative to official) |", "|:--|--:|--:|--:|",
        sprintf("| %s | %s | %.1f | %.2f |", c("White born-again Protestants (official)", r$name[!is.na(r$name)]),
                f(c(r$gap[o], r$gap[!is.na(r$name)])), c(r$se[o], r$se[!is.na(r$name)]),
                c(1, r$pop_category[!is.na(r$name)] / r$pop_category[o])),
        "", "## Each group's own gap against people in no group (joint 95% band)", "",
        "| Group | Gap | SE | Low | High | Voters |", "|:--|--:|--:|--:|--:|--:|",
        sprintf("| %s | %s | %.1f | %s | %s | %s |", gg$group, f(gg$gap), gg$se, f(gg$low), f(gg$high), format(gg$n, big.mark = ",")),
        "", "## Breakdown frontier", "", "| Target (x official) | Reached | Moved (% of official) | Change | Gap |", "|--:|:--|--:|:--|--:|",
        sprintf("| %.2f | %s | %s | %s | %s |", fr$ratio, ifelse(fr$reached, "yes", "no"),
                ifelse(fr$reached, formatC(100 * fr$moved, digits = 0, format = "f"), ""),
                ifelse(fr$reached, fr$change, ""), ifelse(fr$reached, f(fr$gap), "")))
writeLines(md, file.path(OUT, "evangelical_ces.md"))
cat(md, sep = "\n")
