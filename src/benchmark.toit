// Copyright (C) 2025 Toit contributors.
// Use of this source code is governed by an MIT-style license that can be
// found in the LICENSE file.

import system show process-stats

/**
Runs the $block and prints how long it takes and how much memory it allocates.

If there is more than one of the $iterations, the results are for one of them.
*/
log-execution-time name/string --iterations/int=1 --allocations/bool=true [block] -> none:
  assert: iterations > 0
  stats := List 5
  process-stats stats
  bytes-allocated := stats[4]

  duration ::= Duration.of:
    iterations.repeat: block.call

  process-stats stats
  bytes-allocated = stats[4] - bytes-allocated

  if iterations == 1:
    print "$name: $(%.2f duration.in-us/1000.0) ms"
    if allocations: print "$name: $(%.3f bytes-allocated/1000.0) kb"
  else:
    print "$name - time per iteration: $(%.2f duration.in-us/1000.0/iterations) ms (total $duration)"
    if allocations: print "$name - allocated per iteration: $(%.3f bytes-allocated/1000.0/iterations) kb"
