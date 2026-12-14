"""Pembagian data train / validasi / test (murni numpy, mudah diuji)."""
import numpy as np


def make_splits(ds, holdout, seed=42, val_frac=0.15, test_frac=0.15):
    """ds: {nama_folder: [path, ...]}.
    holdout = jumlah ORANG yang disembunyikan sepenuhnya (jadi 'orang asing' saat uji).
    holdout == 0 -> model FINAL: tidak ada test, semua foto dipakai belajar (val tetap ada
    untuk early stopping).
    Return (known, unknown, splits) dengan splits = {"train"/"val"/"test": [(path, idx_kelas)]}"""
    rng = np.random.default_rng(seed)
    order = [str(x) for x in rng.permutation(sorted(ds))]
    unknown = sorted(order[:holdout])
    known = sorted(order[holdout:])
    splits = {"train": [], "val": [], "test": []}
    for ci, f in enumerate(known):
        idx = rng.permutation(len(ds[f]))
        files = [ds[f][i] for i in idx]
        n = len(files)
        n_val = max(1, round(val_frac * n))
        n_test = 0 if holdout == 0 else max(1, round(test_frac * n))
        splits["test"] += [(p, ci) for p in files[:n_test]]
        splits["val"] += [(p, ci) for p in files[n_test:n_test + n_val]]
        splits["train"] += [(p, ci) for p in files[n_test + n_val:]]
    return known, unknown, splits
