# integrate

OmniBenchmark integration/batch-correction module. Currently implements Harmony (`harmony-r`).

## Setup

```bash
pixi install
pixi run check
```

## Usage

Arguments are parsed with [obkit](https://github.com/omnibenchmark/obkit)
(`r-obkit`), omnibenchmark api 0.8.0. Run from the module root; inputs come from
the INTG8 stage schema (`src/common/schema/INTG8.json`), the output path from
`--output corrected_tsv=PATH`, and `--theta` and `--random_seed` are required. The batch column is
`batch_var` in `--properties_info`.

```bash
Rscript harmony.R \
  --embedding_tsv path/to/pc_exact_embedding.tsv \
  --loadings_tsv path/to/pc_exact_loadings.tsv \
  --normalized_selected_h5 path/to/normalized_selected.h5 \
  --rawdata_h5ad path/to/be1.h5ad \
  --properties_info path/to/be1_properties.yaml \
  --theta 2 \
  --random_seed 42 \
  --output corrected_tsv=out/in_harmony_corrected.tsv
```

`--loadings_tsv` and `--normalized_selected_h5` are part of the stage contract
but not read.

## Output

`corrected_tsv`: the corrected embedding, one row per cell.

```
cell_id    corrected_dim1  corrected_dim2  ...  corrected_dim50
AAACCT...  0.312           -1.045          ...  0.008
```

## Entrypoints

| Entrypoint  | Script      | Method  |
|-------------|-------------|---------|
| `harmony-r` | harmony.R   | Harmony |
