# Publication figures.

arm_colors <- c("Placebo" = "#1F4E79", "D-penicillamine" = "#B85C38")

theme_trial <- function() {
  ggplot2::theme_bw(base_size = 12) +
    ggplot2::theme(
      panel.grid.minor = ggplot2::element_blank(),
      plot.title = ggplot2::element_text(face = "bold", size = 13),
      plot.subtitle = ggplot2::element_text(color = "grey30", size = 10),
      legend.position = "bottom",
      legend.title = ggplot2::element_blank()
    )
}

save_png <- function(plot, path, width, height) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  ggplot2::ggsave(path, plot, width = width, height = height, dpi = 300, bg = "white")
  invisible(path)
}

km_data_frame <- function(fit) {
  s <- summary(fit)
  data.frame(
    time = s$time,
    surv = s$surv,
    lower = s$lower,
    upper = s$upper,
    n.risk = s$n.risk,
    n.event = s$n.event,
    n.censor = s$n.censor,
    arm = sub("^arm=", "", as.character(s$strata)),
    stringsAsFactors = FALSE
  )
}

plot_km_with_risk <- function(trial, fit = fit_km_death(trial)) {
  g <- survminer::ggsurvplot(
    fit,
    data = trial,
    conf.int = TRUE,
    censor = TRUE,
    risk.table = TRUE,
    risk.table.height = 0.28,
    break.time.by = 2,
    xlim = c(0, 12),
    xlab = "Years from randomization",
    ylab = "Survival probability",
    legend.title = "",
    legend.labs = c("Placebo", "D-penicillamine"),
    palette = unname(arm_colors),
    pval = TRUE,
    pval.method = TRUE,
    surv.median.line = "hv",
    ggtheme = theme_trial(),
    tables.theme = survminer::theme_cleantable(),
    title = "Overall survival by randomized treatment"
  )
  g$plot <- g$plot +
    ggplot2::labs(
      subtitle = "Death is the event. Transplant and last contact are censored. Tick marks are censored observations."
    )
  g
}

save_ggsurvplot <- function(g, path, width = 9, height = 7.4) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  grDevices::png(path, width = width, height = height, units = "in", res = 300, bg = "white")
  print(g)
  grDevices::dev.off()
  invisible(path)
}

plot_schoenfeld <- function(zph) {
  # Build a tidy Schoenfeld plot from cox.zph without relying on survminer internals.
  tt <- zph$time
  y <- zph$y
  vars <- colnames(y)
  df <- do.call(rbind, lapply(seq_along(vars), function(j) {
    data.frame(
      time = tt,
      residual = y[, j],
      variable = vars[j],
      stringsAsFactors = FALSE
    )
  }))
  ggplot2::ggplot(df, ggplot2::aes(x = time, y = residual)) +
    ggplot2::geom_hline(yintercept = 0, color = "grey50") +
    ggplot2::geom_point(alpha = 0.55, size = 1.4, color = "#1F4E79") +
    ggplot2::geom_smooth(method = "loess", se = TRUE, color = "#B85C38", fill = "#B85C38", alpha = 0.15, linewidth = 0.8) +
    ggplot2::facet_wrap(~ variable, scales = "free_y") +
    ggplot2::labs(
      title = "Schoenfeld residuals from the adjusted Cox model",
      subtitle = "A flat smoother supports proportional hazards. Time is on the Kaplan-Meier transform used by cox.zph.",
      x = "Transformed time",
      y = "Scaled Schoenfeld residual"
    ) +
    theme_trial()
}

plot_forest <- function(hr_df) {
  hr_df$Term <- factor(hr_df$Term, levels = rev(hr_df$Term))
  ggplot2::ggplot(hr_df, ggplot2::aes(x = HR, y = Term)) +
    ggplot2::geom_vline(xintercept = 1, linetype = "dashed", color = "grey40") +
    ggplot2::geom_errorbar(ggplot2::aes(xmin = LCL, xmax = UCL), width = 0.18, orientation = "y", color = "#1F4E79") +
    ggplot2::geom_point(size = 2.6, color = "#B85C38") +
    ggplot2::scale_x_log10() +
    ggplot2::labs(
      title = "Hazard ratios for death",
      subtitle = "Unadjusted and Mayo-covariate-adjusted Cox models. Values above 1 favor placebo.",
      x = "Hazard ratio (log scale)",
      y = NULL
    ) +
    theme_trial()
}

cif_data_frame <- function(ci) {
  keys <- setdiff(names(ci), "Tests")
  rows <- lapply(keys, function(k) {
    obj <- ci[[k]]
    parts <- strsplit(k, " ")[[1]]
    event_code <- parts[length(parts)]
    arm <- paste(parts[-length(parts)], collapse = " ")
    data.frame(
      time = obj$time,
      cif = obj$est,
      arm = arm,
      event = ifelse(event_code == "1", "Transplant", "Death"),
      stringsAsFactors = FALSE
    )
  })
  do.call(rbind, rows)
}

plot_cif <- function(ci) {
  df <- cif_data_frame(ci)
  df$arm <- factor(df$arm, levels = names(arm_colors))
  ggplot2::ggplot(df, ggplot2::aes(x = time, y = cif, color = arm)) +
    ggplot2::geom_step(linewidth = 0.9) +
    ggplot2::facet_wrap(~ event) +
    ggplot2::scale_color_manual(values = arm_colors) +
    ggplot2::scale_y_continuous(labels = scales::percent_format(accuracy = 1), limits = c(0, 0.7)) +
    ggplot2::scale_x_continuous(breaks = seq(0, 12, 2), limits = c(0, 12.5)) +
    ggplot2::labs(
      title = "Cumulative incidence of death and liver transplant",
      subtitle = "Aalen-Johansen estimates. Each event is a competing risk for the other.",
      x = "Years from randomization",
      y = "Cumulative incidence"
    ) +
    theme_trial()
}

plot_consort <- function(counts) {
  boxes <- data.frame(
    x = c(0, 0, -1.2, 1.2, -1.2, 1.2),
    y = c(3.3, 2.15, 0.95, 0.95, -0.25, -0.25),
    label = c(
      sprintf("Public PBC extract\nN = %d", counts$extract_n),
      sprintf("Randomized ITT population\nN = %d\nDeclined randomization, followed: %d",
              counts$randomized_n, counts$declined_n),
      sprintf("D-penicillamine\nN = %d", counts$dpca_n),
      sprintf("Placebo\nN = %d", counts$placebo_n),
      sprintf("Deaths: %d\nTransplants: %d\nCensored: %d",
              counts$deaths_dpca, counts$tx_dpca, counts$dpca_n - counts$deaths_dpca - counts$tx_dpca),
      sprintf("Deaths: %d\nTransplants: %d\nCensored: %d",
              counts$deaths_placebo, counts$tx_placebo, counts$placebo_n - counts$deaths_placebo - counts$tx_placebo)
    ),
    stringsAsFactors = FALSE
  )
  ggplot2::ggplot() +
    ggplot2::geom_segment(ggplot2::aes(x = 0, xend = 0, y = 3.02, yend = 2.52), color = "grey35") +
    ggplot2::geom_segment(ggplot2::aes(x = 0, xend = 0, y = 1.72, yend = 1.48), color = "grey35") +
    ggplot2::geom_segment(ggplot2::aes(x = -1.2, xend = 1.2, y = 1.48, yend = 1.48), color = "grey35") +
    ggplot2::geom_segment(ggplot2::aes(x = -1.2, xend = -1.2, y = 1.48, yend = 1.28), color = "grey35") +
    ggplot2::geom_segment(ggplot2::aes(x = 1.2, xend = 1.2, y = 1.48, yend = 1.28), color = "grey35") +
    ggplot2::geom_segment(ggplot2::aes(x = -1.2, xend = -1.2, y = 0.62, yend = 0.18), color = "grey35") +
    ggplot2::geom_segment(ggplot2::aes(x = 1.2, xend = 1.2, y = 0.62, yend = 0.18), color = "grey35") +
    ggplot2::geom_label(
      data = boxes,
      ggplot2::aes(x = x, y = y, label = label),
      size = 3.2, label.size = 0.3, fill = "#F7F4EF", lineheight = 0.95
    ) +
    ggplot2::coord_cartesian(xlim = c(-2.3, 2.3), ylim = c(-0.85, 3.75)) +
    ggplot2::labs(
      title = "Analysis population",
      subtitle = "Efficacy analyses use the 312 randomized patients."
    ) +
    ggplot2::theme_void(base_size = 12) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", hjust = 0.5),
      plot.subtitle = ggplot2::element_text(hjust = 0.5, color = "grey30")
    )
}
