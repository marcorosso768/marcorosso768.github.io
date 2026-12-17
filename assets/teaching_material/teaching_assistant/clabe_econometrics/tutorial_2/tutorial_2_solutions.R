#=======================================================================
#  Econometrics -- Tutorial 2 (17 December 2026)
#  Chapter 12, Quiz 2, Part B  (instrumental variables)
#  Data: firms.csv (simulated, 800 manufacturing firms), year 2023 only
#
#  SOLUTIONS: complete code, with the results in the comments.
#  Ctrl+Enter (Windows) / Cmd+Enter (Mac) runs the current line.
#=======================================================================


#-----------------------------------------------------------------------
# 0. SETUP
#-----------------------------------------------------------------------

# install.packages(c("estimatr", "car"))   # only once per computer
library(estimatr)   # lm_robust(), iv_robust()
library(car)        # linearHypothesis(), deltaMethod()

# Load the data: Environment pane -> Import Dataset -> From Text (base).
# Copy here the read.csv() line printed in the Console and change the
# name on the left of <- to d (RStudio calls the object firms).
d <- read.csv("firms.csv")

# Cross section: keep only 2023
d23 <- subset(d, year == 2023)
dim(d23)                      # 800 firms, 15 variables


#=======================================================================
# THE FOUR REGRESSIONS
#=======================================================================
# Controls (included exogenous variables): log(capital), age, age^2
# Endogenous regressor: log(employees)
# Instruments: log(wage), subsidy  [ + mgr_educ in (4) ]
# I(age^2) squares age inside the formula: without I(), R would read
# ^ as formula syntax and not as a power.

#--- (1) OLS
m1 <- lm_robust(log(va) ~ log(employees) + log(capital) + age + I(age^2),
                data = d23)
summary(m1)
# log(employees) 1.018 (0.019)

#--- (2) First stage: the endogenous regressor on instruments AND controls
m2 <- lm_robust(log(employees) ~ log(wage) + subsidy + log(capital) + age + I(age^2),
                data = d23)
summary(m2)
# log(wage) -1.248 (t = -7.21), subsidy 0.052 (t = 10.41)

#--- (3) TSLS with iv_robust:  Y ~ X + W | Z + W
# Left of |: all regressors (endogenous and controls).
# Right of |: all exogenous variables (instruments and controls).
# diagnostics = TRUE adds the first-stage F and the overidentification test.
m3 <- iv_robust(log(va) ~ log(employees) + log(capital) + age + I(age^2) |
                  log(wage) + subsidy + log(capital) + age + I(age^2),
                data = d23, diagnostics = TRUE)
summary(m3)
# log(employees) 0.590 (0.050), log(capital) 0.323 (0.024)
# Diagnostics: Weak instruments 118.41; Overidentifying 1.225 (p 0.268)

#--- (4) TSLS adding mgr_educ as a third instrument
m4 <- iv_robust(log(va) ~ log(employees) + log(capital) + age + I(age^2) |
                  log(wage) + subsidy + mgr_educ + log(capital) + age + I(age^2),
                data = d23, diagnostics = TRUE)
summary(m4)
# log(employees) 0.976; Weak instruments 147.73; Overidentifying 140.23


#=======================================================================
# QUESTIONS
#=======================================================================

#--- B1. First-stage F-statistic of (3)
m3$diagnostic_first_stage_fstatistic
# F = 118.41 > 10: the instruments are not weak

#--- DEEP DIVE 1. The first-stage F is a joint test on the first stage  (ready to run)
# H0: the coefficients on both instruments are zero in regression (2), q = 2
linearHypothesis(m2, c("log(wage) = 0", "subsidy = 0"), test = "F")
# F = 118.41: exactly the number reported by iv_robust
# Rule of thumb: F < 10 -> weak instruments, TSLS biased towards OLS and
# its normal approximation unreliable. Here F is about 12 times larger.

#--- B2. Overidentification test of (3)
m3$diagnostic_overid_test
# J = 1.23, df = m - k = 2 - 1 = 1, p-value 0.268 < 2.71: not rejected

#--- DEEP DIVE 2. What the J-test compares  (ready to run)
# TSLS with one instrument at a time (exactly identified):
coef(iv_robust(log(va) ~ log(employees) + log(capital) + age + I(age^2) |
                 log(wage) + log(capital) + age + I(age^2), data = d23))["log(employees)"]   # 0.532
coef(iv_robust(log(va) ~ log(employees) + log(capital) + age + I(age^2) |
                 subsidy + log(capital) + age + I(age^2), data = d23))["log(employees)"]     # 0.624
coef(iv_robust(log(va) ~ log(employees) + log(capital) + age + I(age^2) |
                 mgr_educ + log(capital) + age + I(age^2), data = d23))["log(employees)"]    # 1.485
# wage and subsidy give similar estimates -> small J in (3).
# mgr_educ gives a very different one -> J = 140.2 in (4).
# J by hand, homoskedasticity-only version (Key Concept 12.6): regress the
# TSLS residuals on instruments and controls, J = m x F
d23$u3 <- log(d23$va) - as.vector(model.matrix(~ log(employees) + log(capital) + age + I(age^2),
                                               data = d23) %*% coef(m3))
aux <- lm(u3 ~ log(wage) + subsidy + log(capital) + age + I(age^2), data = d23)
2 * linearHypothesis(aux, c("log(wage) = 0", "subsidy = 0"))$F[2]
# 1.23: almost the same as the robust version, 1.225

#--- B3. 99% CI for the elasticity with respect to employees, (3)
coef(m3)["log(employees)"] + c(-2.576, 2.576) * m3$std.error["log(employees)"]
# [0.462, 0.718] -> answer 0.718

#--- B4. Constant returns to scale in (3): H0: b_employees + b_capital = 1
linearHypothesis(m3, "log(employees) + log(capital) = 1", test = "Chisq")
# q x F = 7.00 > 6.63, p-value 0.008: rejected at 5% and at 1% (sum 0.913: decreasing returns)

#--- DEEP DIVE 3. Polynomials and interactions  (ready to run)
b <- coef(m3)
b["age"]; b["I(age^2)"]                   # 0.0261 and -0.000527
-b["age"] / (2 * b["I(age^2)"])           # turning point: 24.8 years
deltaMethod(m3, "-age / (2 * `I(age^2)`)")  # SE 1.37: 95% CI [22.1, 27.5]
# Effect of one more year of age: b_age + 2 b_age2 x age
b["age"] + 2 * b["I(age^2)"] * c(10, 30, 50)   # +1.6%, -0.5%, -2.7%
linearHypothesis(m3, c("age = 0", "I(age^2) = 0"), test = "Chisq")   # 115.27: age matters
# Interaction between two dummies (OLS, for interpretation only)
mi <- lm_robust(log(va) ~ log(employees) + log(capital) + age + I(age^2) + rd * exporter,
                data = d23)
round(coef(mi)[c("rd", "exporter", "rd:exporter")], 3)   # 0.084, 0.216, -0.081
# R&D: +8.4% for non-exporters; 0.084 - 0.081 = +0.3% for exporters
linearHypothesis(mi, "rd + rd:exporter = 0", test = "Chisq")    # 0.006: no effect for exporters

#--- B5-B8: read off the four regressions
round(cbind(OLS = coef(m1)[2], TSLS_3 = coef(m3)[2], TSLS_4 = coef(m4)[2]), 3)
# 1.018, 0.590, 0.976
# B5: productivity known to the firm, unobserved: OLS biased upward
# B6: ln(wage) -1.25 in the first stage: 1% higher labour cost, 1.25% fewer
#     workers -> relevant instrument
# B7 correct: first-stage F > 10 (118.41); J in (4) rejected at 1% (140.2);
#     CRS rejected at 5% in (3) (7.00; also at 1%); (4) close to OLS (0.976 vs 1.018).
#     Wrong: "(4) is preferable because its F is larger".
# B8 correct: mgr_educ likely invalid; wage exogenous if it affects value
#     added only through employees; J has power if only one instrument is bad.
#     Wrong: (3) exactly identified (m = 2 > k = 1); capital endogenous.

# End of script
