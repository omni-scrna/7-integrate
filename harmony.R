#!/usr/bin/env Rscript
# Harmony batch correction module for omnibenchmark.
#
# Reads uncorrected embeddings (embedding_tsv) and batch labels from the obs
# group of rawdata_h5ad (without loading the count matrix), with the batch
# column named by properties_info's batch_var; runs Harmony, and writes the
# corrected embedding (cell_id + corrected_dim1..k) to corrected_tsv.

suppressPackageStartupMessages({
  library(harmony)
  library(rhdf5)
  library(data.table)
  library(magrittr)
  library(yaml)
  library(obkit)
})

# Inputs from the INTG8 stage schema; only embedding_tsv, rawdata_h5ad and
# properties_info are read (loadings_tsv and normalized_selected_h5 are passed
# by the stage but unused here).
#   theta        Harmony diversity penalty (higher = more correction); no default
#   random_seed  set.seed() before RunHarmony(): its k-means initialization of
#                the cluster centroids is random; no default
args <- cli_schema("src/common/schema/INTG8.json") |>
  cli_params(theta = "numeric", random_seed = "integer") |>
  cli_outputs("corrected_tsv") |>
  cli_parse()
print_cmdline()
print_args(args)

props <- yaml::read_yaml(args$properties_info)
if (is.null(props$batch_var) || props$batch_var == "")
  stop("batch_var is required in properties_info for integration")
args$batch_variable <- props$batch_var


main <- function() {
  batch_variable <- args$batch_variable
  cat(sprintf("  batch_variable (from properties.info): %s\n", batch_variable))

  # get read cell ids and batch values form obs in h5ad without reading X
  cell_ids   <- h5read(args$rawdata_h5ad, paste0("obs/", "_index")) %>%
    as.character()
  batch_vals <- h5read(args$rawdata_h5ad, paste0("obs/", batch_variable)) %>%
    as.character()
  meta_dt    <- data.table(
    cell_id = cell_ids,
    batch   = batch_vals
  )

  # get pca embedding
  pca_df  <- fread(args$embedding_tsv)
  pc_cols <- colnames(pca_df)[grep('PC', colnames(pca_df))]
  embedding <- as.matrix(pca_df[, ..pc_cols]) # cells x PCs
  rownames(embedding) <- pca_df$cell_id
  cat(sprintf("  embedding (cells x PCs): %d x %d\n", nrow(embedding), ncol(embedding)))

  # subset obs to the post-filter cells present in the pca tsv
  meta_dt_filt <- meta_dt %>%
    .[cell_id %chin% pca_df$cell_id] %>%
    data.table::setkey('cell_id')
  # make sure batch values are in correct order
  meta_dt_filt <- meta_dt_filt[pca_df$cell_id]
  
  cat(sprintf("  batch variable '%s': %d levels (%s)\n",
    batch_variable, length(unique(meta_dt_filt$batch)),
    paste(unique(meta_dt_filt$batch), collapse = ", "))) 

  set.seed(args$random_seed)
  corrected <- RunHarmony(
    data_mat   = embedding,
    meta_data  = data.frame(meta_dt_filt),
    vars_use   = "batch",
    theta      = args$theta,
    verbose    = TRUE
  ) 

  colnames(corrected) <- paste0("corrected_dim", seq_len(ncol(corrected)))
  out <- args$outputs[["corrected_tsv"]]
  fwrite(data.table(cell_id = rownames(corrected), corrected), out, sep = "\t",
    quote = FALSE, row.names = FALSE)
  cat(sprintf("  wrote: %s\n", out))
}

if (sys.nframe() == 0L) {
  main()
}
