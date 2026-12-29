// Copyright (C) 2026 Toit contributors.
// Use of this source code is governed by an MIT-style license that can be
// found in the LICENSE file.

main:
  total := 0
  200.repeat: | r |
    parts := []
    2000.repeat: parts.add "item-$it-$r"
    joined := parts.join ","
    split := joined.split ","
    split.do: total += it.size
    total += (joined.index-of "item-1999")
    total += joined.to-byte-array.size
  print total
