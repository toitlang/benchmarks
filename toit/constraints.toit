// Copyright (C) 2026 Toit contributors.
// Use of this source code is governed by an MIT-style license that can be
// found in the LICENSE file.

import benchmarks.benchmark show log-execution-time
import benchmarks.constraints show run-constraints

main:
  log-execution-time "Constraints" --iterations=10: run-constraints
