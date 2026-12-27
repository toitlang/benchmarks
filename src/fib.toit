// Copyright (C) 2026 Toit contributors.
// Use of this source code is governed by an MIT-style license that can be
// found in the LICENSE file.

fib n:
  if n <= 2: return n
  return (fib n - 1) + (fib n - 2)

main:
  print (fib 40)
