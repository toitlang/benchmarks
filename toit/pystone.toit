// Copyright (C) 2025 Toit contributors.
// Use of this source code is governed by an MIT-style license that can be
// found in the LICENSE file.

import benchmarks.benchmark show log-execution-time
import benchmarks.pystone show pystones

main:
  log-execution-time "Pystone" --iterations=10: pystones
