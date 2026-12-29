// Copyright (C) 2025 Toit contributors.
// Use of this source code is governed by an MIT-style license that can be
// found in the LICENSE file.

import benchmarks.benchmark show log-execution-time
import benchmarks.richards show run-richards

main:
  log-execution-time "Richards" --iterations=10: run-richards
