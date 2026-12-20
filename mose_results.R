library(readxl)
library(ggplot2)
library(sandwich)   

library(lmtest)     


#sea to lagoon, 2015 to 2019 model

columns <- c("time_x", "level_x", "time_y", "level_y")

before <- read_excel("Data.xlsx", sheet = "regression_no_Mose",
                     skip = 3, col_names = columns)

slr <- lm(level_y ~ level_x, data = before)
summary(slr)                                   # intercept -0.0053, slope 1.0005, R2 0.985
cor(before$level_x, before$level_y, use = "complete.obs")   # 0.993



tides <- read_excel("Data.xlsx", sheet = "did_tides",
                    range = cell_cols("A:H"))

tides$Y     <- tides$Y_lagoon_minus_sea_cm
tides$treat <- tides$treated
nrow(tides)                                    


#correlation matrix and descriptive tables 

vars <- data.frame("Sea level at peak (cm)"           = tides$sea_level_cm,
                   "Observed peak at Punta Salute (cm)" = tides$observed_peak_cm,
                   "Y = city - sea (cm)"               = tides$Y,
                   "Treat (big tide)"                  = tides$treat,
                   "Post (from Oct 2020)"              = tides$post,
                   check.names = FALSE)

descriptives <- data.frame(N         = sapply(vars, length),
                           Mean      = sapply(vars, mean),
                           Std.dev.  = sapply(vars, sd),
                           Min       = sapply(vars, min),
                           Max       = sapply(vars, max))
round(descriptives, 2)

correlation <- cor(data.frame(Y = tides$Y, Sea_level = tides$sea_level_cm,
                              Treat = tides$treat, Post = tides$post))
round(correlation, 2)


# four averages, three differences DID 2 x2

four_averages <- tapply(tides$Y, list(Group = ifelse(tides$treat == 1, "Big", "Moderate"),
                                      Post  = ifelse(tides$post == 1, "After", "Before")), mean)
four_averages <- four_averages[c("Moderate", "Big"), c("Before", "After")]
four_averages
table(tides$treat, tides$post)                

change <- four_averages[, "After"] - four_averages[, "Before"]
change
DiD <- change["Big"] - change["Moderate"]
DiD                                           

#DID 2x2 regression 


did <- lm(Y ~ treat + post + treat:post, data = tides)

summary(did)                                   

robust <- vcovHC(did, type = "HC1")            
coeftest(did, vcov = robust)                   
coefci(did, vcov = robust)                     
waldtest(did, vcov = robust, test = "F")       

#assumptions(***AI written***) 
# MLR.5 Breusch-Pagan test (H0: homoskedasticity)
bptest(did)                     

# spread of the residuals in each of the four groups
tides$residual <- resid(did)
aggregate(residual ~ treat + post, data = tides, FUN = sd)   


# Standard errors clustered by season (tides in the same season are not independent)
coeftest(did, vcov = vcovCL(did, cluster = ~ season))        

# Sea level as a control: delta hardly changes
did_sea <- lm(Y ~ treat + post + treat:post + sea_level_cm, data = tides)
coeftest(did_sea, vcov = vcovHC(did_sea, type = "HC1"))      


#event study(***AI written***)
# one dummy per season, interacted with Treat; reference season = 2019 (2019/20)

tides$season_f <- relevel(factor(tides$season), ref = "2019")

event <- lm(Y ~ treat + season_f + treat:season_f, data = tides)
# Treat x 2016 and Treat x 2017 are NA: no big tides in those seasons (MLR.3)

event_robust <- vcovHC(event, type = "HC1")
event_table  <- coeftest(event, vcov = event_robust)
event_table

# keep only the Treat x season coefficients
rows <- grep("treat:season_f", rownames(event_table))
es <- data.frame(season   = as.numeric(sub("treat:season_f", "", rownames(event_table)[rows])),
                 estimate = event_table[rows, 1],
                 se       = event_table[rows, 2])
es <- rbind(es, data.frame(season = 2019, estimate = 0, se = 0))      # reference season
es <- rbind(es, data.frame(season = c(2016, 2017), estimate = NA, se = NA))  # not estimable
es <- es[order(es$season), ]
es$lower <- es$estimate - 1.96 * es$se
es$upper <- es$estimate + 1.96 * es$se
rownames(es) <- NULL
round(es, 2)

# Joint test: all pre-2020 coefficients = 0 (Wald test with robust SE)
pre_names <- c("treat:season_f2014", "treat:season_f2015", "treat:season_f2018")
b <- coef(event)[pre_names]
V <- event_robust[pre_names, pre_names]
F_pre <- as.numeric(t(b) %*% solve(V) %*% b) / length(b)
c(F = F_pre, p.value = 1 - pf(F_pre, length(b), df.residual(event)))   # F = 2.99, p = 0.03

# Linear pre-trend: does the gap between big and moderate tides grow before 2020?
pre_trend <- lm(Y ~ treat * season, data = subset(tides, season < 2020))
coeftest(pre_trend, vcov = vcovHC(pre_trend, type = "HC1"))["treat:season", ]  # 0.39, p = 0.21

#event study(***AI written***)

season_labels <- paste0(2014:2023, "/", substr(2015:2024, 3, 4))   # "2014/15", ...

mixtape_theme <- theme_bw(base_size = 12) +
  theme(panel.grid        = element_blank(),
        plot.title        = element_text(hjust = 0.5, size = 15),
        plot.subtitle     = element_text(hjust = 0.5, size = 12),
        axis.text.x       = element_text(angle = 45, hjust = 1),
        axis.text.y       = element_text(angle = 90, hjust = 0.5),
        legend.position   = "bottom",
        legend.title      = element_blank(),
        legend.background = element_blank(),
        legend.box.background = element_rect(colour = "black", linewidth = 0.3),
        plot.background   = element_rect(fill = "white", colour = NA))

# (a) Disconnected: dots and 95% confidence intervals
ggplot(es, aes(x = season, y = estimate)) +
  geom_hline(yintercept = 0) +
  geom_vline(xintercept = 2019, linetype = "dashed") +
  geom_errorbar(aes(ymin = lower, ymax = upper, linetype = "95% Confidence interval"),
                width = 0.15, colour = "grey50", na.rm = TRUE) +
  geom_point(aes(shape = "Estimated coefficient"), size = 2.5, na.rm = TRUE) +
  scale_shape_manual(values = 16) +
  scale_linetype_manual(values = "solid") +
  scale_x_continuous(breaks = 2014:2023, labels = season_labels) +
  labs(title = "Difference-in-differences regression",
       subtitle = "Disconnected event study graphic",
       x = "Season (October-September)",
       y = "Estimated effect on city - sea gap (cm)") +
  mixtape_theme

ggsave("event_study_disconnected.png",
       width = 7, height = 5, dpi = 300)

# (b) Connected: line and dashed 95% confidence band
# 2016 and 2017 have no estimate, so the line goes straight from 2015 to 2018
es_line <- subset(es, !is.na(estimate))

ggplot(es_line, aes(x = season)) +
  geom_hline(yintercept = 0) +
  geom_vline(xintercept = 2019, linetype = "dashed") +
  geom_line(aes(y = estimate, linetype = "Estimated coefficient"), colour = "grey45", linewidth = 1.2) +
  geom_line(aes(y = lower, linetype = "95% Confidence interval"), colour = "grey45") +
  geom_line(aes(y = upper, linetype = "95% Confidence interval"), colour = "grey45") +
  scale_linetype_manual(values = c("Estimated coefficient" = "solid",
                                   "95% Confidence interval" = "dashed"),
                        breaks = c("Estimated coefficient", "95% Confidence interval")) +
  scale_x_continuous(breaks = 2014:2023, labels = season_labels) +
  labs(title = "Difference-in-differences regression",
       subtitle = "Connected event study graphic",
       x = "Season (October-September)",
       y = "Estimated effect on city - sea gap (cm)") +
  mixtape_theme +
  theme(legend.key.width = unit(1.5, "cm"))

ggsave("event_study_connected.png",
       width = 7, height = 5, dpi = 300)


#Falsifications(***AI written***)
delta_robust <- function(model, term) {
  ct <- coeftest(model, vcov = vcovHC(model, type = "HC1"))
  ct[term, c(1, 2, 4)]
}

# (a) placebo outcome: sea level instead of Y (should be 0)
placebo_outcome <- lm(sea_level_cm ~ treat + post + treat:post, data = tides)

# (b) placebo groups: only moderate tides, 90-99 cm "treated" vs 80-89 cm
moderate <- subset(tides, treat == 0)
moderate$fake_treat <- ifelse(moderate$sea_level_cm >= 90, 1, 0)
placebo_group <- lm(Y ~ fake_treat + post + fake_treat:post, data = moderate)

# (c) placebo date: only pre-2020 tides, pretend MoSE started in season 2018
pre <- subset(tides, season < 2020)
pre$fake_post <- ifelse(pre$season >= 2018, 1, 0)
placebo_date <- lm(Y ~ treat + fake_post + treat:fake_post, data = pre)

falsification <- rbind(
  "Placebo outcome: sea level"         = delta_robust(placebo_outcome, "treat:post"),
  "Placebo groups: 90-99 vs 80-89 cm"  = delta_robust(placebo_group, "fake_treat:post"),
  "Placebo date: 2018 (pre-2020 only)" = delta_robust(placebo_date, "treat:fake_post"),
  "Sea level as control (real delta)"  = delta_robust(did_sea, "treat:post"))
colnames(falsification) <- c("delta", "robust SE", "p-value")
round(falsification, 3)

# composition: were big tides the same size before and after?
aggregate(sea_level_cm ~ treat + post, data = tides, FUN = mean)   # 122.3 vs 121.7


#long-term efficiency analysis(AI written)
annual <- read_excel("Data.xlsx", sheet = "annual_ISPRA",
                     range = cell_cols("A:F"))
names(annual) <- c("year", "msl", "n110", "n110_platform", "n80", "n80_avoided")

estimation <- subset(annual, year >= 1924 & year <= 2019)    # 96 years, before MoSE
estimation$ln_n110 <- log(estimation$n110 + 1)
estimation$trend   <- estimation$year - 1924

#descriptives 
annual_vars <- estimation[, c("msl", "n110", "ln_n110")]
round(data.frame(Mean = sapply(annual_vars, mean), Std.dev. = sapply(annual_vars, sd),
                 Min = sapply(annual_vars, min), Max = sapply(annual_vars, max)), 2)
sum(estimation$n110 == 0)                                    

loglin <- lm(ln_n110 ~ msl, data = estimation)
summary(loglin)                                              

newey_west <- NeweyWest(loglin, lag = 3, prewhite = FALSE)
coeftest(loglin, vcov = newey_west)                          
coefci(loglin, vcov = newey_west)

gamma1 <- coef(loglin)["msl"]
100 * (exp(gamma1) - 1)                                     
exp(gamma1 * sd(estimation$msl)) - 1                        

# tests for the annual model
bptest(loglin)                                              
bgtest(loglin, order = 3)                                   
dwtest(loglin)                                              

# Robustness: time trend and first differences
loglin_trend <- lm(ln_n110 ~ msl + trend, data = estimation)
coeftest(loglin_trend, vcov = NeweyWest(loglin_trend, lag = 3, prewhite = FALSE))   # 0.085

first_diff <- data.frame(d_ln = diff(estimation$ln_n110), d_msl = diff(estimation$msl))
loglin_fd <- lm(d_ln ~ d_msl, data = first_diff)
coeftest(loglin_fd, vcov = NeweyWest(loglin_fd, lag = 3, prewhite = FALSE))         # 0.096


# predicted number of triggering events: exp(gamma0 + gamma1 * msl) - 1
predict_n110 <- function(msl) exp(predict(loglin, newdata = data.frame(msl = msl))) - 1

out_of_sample <- subset(annual, year >= 2020)
out_of_sample$predicted <- predict_n110(out_of_sample$msl)
out_of_sample[, c("year", "msl", "n110_platform", "predicted")]
colSums(out_of_sample[, c("n110_platform", "predicted")])    # 68 observed vs 50 predicted

baseline <- mean(subset(estimation, year >= 2010)$msl)       # 34.1 cm (2010-2019)
rise <- c(0, 5, 10, 20)
scenarios <- data.frame(rise_cm     = rise,
                        about_year  = round(2015 + rise / 0.48),   # 4.8 mm per year
                        msl_cm      = baseline + rise,
                        events_year = predict_n110(baseline + rise))
round(scenarios, 1)


