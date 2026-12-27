// Copyright (C) 2025 Toit contributors.
// Use of this source code is governed by an MIT-style license that can be
// found in the LICENSE file.

import benchmarks.benchmark show log-execution-time
import benchmarks.deltablue show chain-test projection-test

main:
  log-execution-time "Deltablue" --iterations=10:
    10.repeat:
      chain-test 50
      projection-test 50
