# Compilation Times (Intel i9 14900kf)

One direct compile of `src/cafberiht_example.cpp` at `-O3`, on Linux x64. The times for 100 and 1000 are the median of five runs, and the times for 10000 are single runs.

| Compiler | Compilation Time | Base Count | Peak Memory |
|----------|------------------|------------|-------------|
| **GCC 16.2.1** | **0.50s** | 100 | 160 MiB |
| **GCC 16.2.1** | **2.53s** | 1000 | 276 MiB |
| **GCC 16.2.1** | **28m42s** | 10000 | 4052 MiB |
| **Clang 24 (2026-12-25 nightly)** | **0.53s** | 100 | 160 MiB |
| **Clang 24 (2026-12-25 nightly)** | **1.56s** | 1000 | 238 MiB |
| **Clang 24 (2026-12-25 nightly)** | **1m48s** | 10000 | 5186 MiB |

## Earlier measurements

These probably cover the whole CMake build, which compiles the file twice when `CAFBERIHT_GENERATE_ASSEMBLY` is on, so don't compare them directly with the table above.

| Compiler | Hardware | 100 | 1000 | 10000 |
|----------|----------|-----|------|-------|
| MSVC 19.44.35222 | Windows, x64 | 1.30s | 3.61s | 4m38s |
| Clang 19.1.1 | WSL/Linux, x64 | 1.12s | 3.26s | 3m37s |
| GCC 14.2.0 | WSL/Linux, x64 | 0.96s | 4.90s | 54m38s |
