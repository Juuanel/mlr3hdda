\name{LearnerClassifHDDA}
\alias{LearnerClassifHDDA}
\title{High Dimensional Discriminant Analysis Classification Learner}
\description{
  Classification learner for mlr3 that calls HDclassif::hdda().
}
\section{Hyperparameters}{
  Hyperparameters, passed to HDclassif::hdda():
  \describe{
    \item{model}{
      One of the 14 models of hdda() (default "AkjBkQkDk"), or "ALL" to estimate all
      models and keep the one with the highest BIC.}
    \item{d_select}{"Cattell" (default), "BIC" or "CV".}
    \item{threshold}{Strictly within 0 and 1 (default 0.2).}
    \item{scaling}{TRUE or FALSE (default).}
    \item{com_dim}{Common intrinsic dimension (integer >= 1), only used by the
      common dimension models ("AkjBkQkD" to "ABQD"). If not set, it is selected
      with d_select.}
  }
  Other arguments of hdda() (such as cv.dim, cv.threshold, cv.vfold or noise.ctrl) are not supported by this learner, and thus always take their default values.
  Please refer to HDclassif::hdda for more details.
}

\section{Regularization}{
  These are some hyperparameters that can have an influence on regularization : 
  \describe{
    \item{threshold}{Higher values select fewer dimensions. Values between 0.01 and 0.5 are worth exploring, on a log scale.}
    \item{com_dim}{Lower values give a simpler model. It must stay below the number of features. Values from 1 to 10 are a good search space, provided they stay below the number of features (common dimension models only).}
  }
}
\section{Benchmark}{
  \figure{benchmark.png}{options: width="600" alt="Test error rates of HDDA and other learners on sonar and wine (3-fold CV)"}
}
\author{Juanel WALOP}
\examples{

## Benchmark with tuning of the regularization hyperparameters
if (requireNamespace("mlr3learners", quietly = TRUE) &&
    requireNamespace("mlr3tuning", quietly = TRUE) &&
    requireNamespace("kknn", quietly = TRUE) &&
    requireNamespace("glmnet", quietly = TRUE) &&
    requireNamespace("ggplot2", quietly = TRUE) &&
    requireNamespace("evaluate", quietly = TRUE)) {
        
  # Setting up task list ----
  tasks = list(mlr3::tsk("sonar"), mlr3::tsk("wine"))

  # Setting up learner list ----
  knn_learner = mlr3learners::LearnerClassifKKNN$new()$configure(
    id = "knn", k = paradox::to_tune(1, 30))
  knn_learner_tuned = mlr3tuning::auto_tuner(
      learner = knn_learner,
      tuner = mlr3tuning::tnr("grid_search", resolution = 10),
      resampling = mlr3::rsmp("cv", folds = 3),
      measure = mlr3::msr("classif.ce"))

  hdda_threshold_learner = mlr3hdda::LearnerClassifHDDA$new()$configure(
    id = "hdda_threshold",
    threshold = paradox::to_tune(0.01, 0.5, logscale = TRUE))
  hdda_threshold_tuned = mlr3tuning::auto_tuner(
      learner = hdda_threshold_learner,
      tuner = mlr3tuning::tnr("grid_search", resolution = 10),
      resampling = mlr3::rsmp("cv", folds = 3),
      measure = mlr3::msr("classif.ce"))

  hdda_dim_learner = mlr3hdda::LearnerClassifHDDA$new()$configure(
    id = "hdda_dim",
    model = "AkjBkQkD",
    com_dim = paradox::to_tune(1, 10))
  hdda_dim_learner$encapsulate("evaluate", fallback = mlr3::lrn("classif.featureless"))
  hdda_dim_tuned = mlr3tuning::auto_tuner(
      learner = hdda_dim_learner,
      tuner = mlr3tuning::tnr("grid_search"),
      resampling = mlr3::rsmp("cv", folds = 3),
      measure = mlr3::msr("classif.ce"))

  learner_list = list(
    mlr3::lrn("classif.featureless", id = "featureless"),
    mlr3::lrn("classif.cv_glmnet", id = "cv_glmnet"),
    knn_learner_tuned,
    mlr3hdda::LearnerClassifHDDA$new()$configure(id = "hdda"),
    hdda_threshold_tuned,
    hdda_dim_tuned
  )

  # Assembling and running benchmark ----
  set.seed(1)
  grid = mlr3::benchmark_grid(tasks, learner_list, mlr3::rsmp("cv", folds = 3))
  bench = mlr3::benchmark(grid)
  score_dt <- bench$score()

  # Displaying results ----
  plot = (
      ggplot2::ggplot(score_dt, ggplot2::aes(x=classif.ce, y=learner_id))+
      ggplot2::geom_point()+
      ggplot2::facet_grid(task_id ~ .)+
      ggplot2::labs(x="Error", y="Learner")
  )
  print(plot)
}
}
