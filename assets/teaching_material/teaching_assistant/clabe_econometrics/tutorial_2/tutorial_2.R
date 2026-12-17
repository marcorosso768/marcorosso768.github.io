#=======================================================================
#  Econometrics -- Tutorial 2 (17 December 2026)
#  Chapter 12, Quiz 2, Part B  (instrumental variables)
#  Data: firms.csv (simulated, 800 manufacturing firms), year 2023 only
#
#  Today we write the code together. Each question has its task in a
#  comment and an empty space below it: that is where your code goes.
#  The DEEP DIVE parts are ready to run.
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

# Keep only the year 2023, in a new data set called d23 (800 firms)




#=======================================================================
# THE FOUR REGRESSIONS
#=======================================================================
# Controls (included exogenous variables): log(capital), age, age^2
# Endogenous regressor: log(employees)
# Instruments: log(wage), subsidy  [ + mgr_educ in (4) ]
# Hint: write age^2 inside a formula as I(age^2)

# (1) OLS of log(va) on log(employees) and the controls, robust SEs -> m1




# (2) First stage: log(employees) on the instruments and the controls -> m2




# (3) TSLS: log(va) on log(employees) and the controls, instruments
#     log(wage) and subsidy, with diagnostics -> m3
#     Syntax:  iv_robust(Y ~ X + W | Z + W, data = ..., diagnostics = TRUE)




# (4) TSLS as (3), adding mgr_educ as a third instrument -> m4





#=======================================================================
# QUESTIONS
#=======================================================================

# B1. First-stage F-statistic of (3). Two decimals.




#--- DEEP DIVE 1. The first-stage F is a joint test on the first stage  (ready to run)
# H0: the coefficients on both instruments are zero in regression (2), q = 2
linearHypothesis(m2, c("log(wage) = 0", "subsidy = 0"), test = "F")
# Compare with B1. Rule of thumb: F < 10 -> weak instruments.


# B2. Test of overidentifying restrictions (J) of (3). Two decimals.
#     Degrees of freedom? Decision at 10%?




#--- DEEP DIVE 2. What the J-test compares  (ready to run)
# TSLS with one instrument at a time (exactly identified):
coef(iv_robust(log(va) ~ log(employees) + log(capital) + age + I(age^2) |
                 log(wage) + log(capital) + age + I(age^2), data = d23))["log(employees)"]
coef(iv_robust(log(va) ~ log(employees) + log(capital) + age + I(age^2) |
                 subsidy + log(capital) + age + I(age^2), data = d23))["log(employees)"]
coef(iv_robust(log(va) ~ log(employees) + log(capital) + age + I(age^2) |
                 mgr_educ + log(capital) + age + I(age^2), data = d23))["log(employees)"]
# J by hand, homoskedasticity-only version (Key Concept 12.6): regress the
# TSLS residuals on instruments and controls, J = m x F
d23$u3 <- log(d23$va) - as.vector(model.matrix(~ log(employees) + log(capital) + age + I(age^2),
                                               data = d23) %*% coef(m3))
aux <- lm(u3 ~ log(wage) + subsidy + log(capital) + age + I(age^2), data = d23)
2 * linearHypothesis(aux, c("log(wage) = 0", "subsidy = 0"))$F[2]


# B3. 99% confidence interval for the elasticity of value added with
#     respect to employees, regression (3). Upper bound, three decimals.




# B4. Constant returns to scale in (3): the elasticities with respect to
#     employees and capital add up to 1. Report q x F, two decimals.




#--- DEEP DIVE 3. Polynomials and interactions  (ready to run)
b <- coef(m3)
b["age"]; b["I(age^2)"]
-b["age"] / (2 * b["I(age^2)"])                 # turning point
deltaMethod(m3, "-age / (2 * `I(age^2)`)")      # its standard error
b["age"] + 2 * b["I(age^2)"] * c(10, 30, 50)    # effect of one more year at 10, 30, 50
linearHypothesis(m3, c("age = 0", "I(age^2) = 0"), test = "Chisq")
# Interaction between two dummies (OLS, for interpretation only)
mi <- lm_robust(log(va) ~ log(employees) + log(capital) + age + I(age^2) + rd * exporter,
                data = d23)
round(coef(mi)[c("rd", "exporter", "rd:exporter")], 3)
linearHypothesis(mi, "rd + rd:exporter = 0", test = "Chisq")


# B5-B8. Compare OLS (1) and TSLS (3), (4): put the three coefficients
#        on log(employees) side by side.



