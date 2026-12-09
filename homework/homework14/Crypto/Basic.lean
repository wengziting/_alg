/-!
# Crypto — pure-Lean SHA-1, SHA-256, HMAC and Base64 (no FFI, no Mathlib)

A re-implementation of the scope of the `crypto/` sub-package of
https://github.com/ccc-lean/leanai (SHA-1, SHA-256/HMAC, Base64).
Everything is written from the FIPS 180-4 / RFC 2104 / RFC 4648 specifications;
results are cross-checked against Python's `hashlib`/`hmac`/`base64`.
-/
namespace Crypto

private def rotr32 (x : UInt32) (n : UInt32) : UInt32 := (x >>> n) ||| (x <<< (32 - n))
private def rotl32 (x : UInt32) (n : UInt32) : UInt32 := (x <<< n) ||| (x >>> (32 - n))

/-- Read a big-endian 32-bit word. -/
private def be32 (b : ByteArray) (off : Nat) : UInt32 :=
  (b.get! off).toUInt32 <<< 24 ||| (b.get! (off+1)).toUInt32 <<< 16 |||
  (b.get! (off+2)).toUInt32 <<< 8 ||| (b.get! (off+3)).toUInt32

/-- Serialize 32-bit words big-endian. -/
private def wordsToBytes (ws : Array UInt32) : ByteArray := Id.run do
  let mut out := ByteArray.empty
  for w in ws do
    out := out.push (w >>> 24).toUInt8
    out := out.push (w >>> 16).toUInt8
    out := out.push (w >>> 8).toUInt8
    out := out.push w.toUInt8
  return out

/-- Merkle–Damgård padding (64-byte blocks, 64-bit big-endian bit length). -/
def pad (msg : ByteArray) : ByteArray := Id.run do
  let mut out := msg.push 0x80
  while out.size % 64 != 56 do
    out := out.push 0
  let bits : UInt64 := msg.size.toUInt64 * 8
  for i in [0:8] do
    out := out.push (bits >>> ((7 - i).toUInt64 * 8)).toUInt8
  return out

/-! ### SHA-256 -/

def K256 : Array UInt32 :=
  #[0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
  0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
  0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
  0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
  0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
  0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2]

def H256 : Array UInt32 :=
  #[0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19]

def sha256 (msg : ByteArray) : ByteArray := Id.run do
  let data := pad msg
  let mut h := H256
  for blk in [0:data.size / 64] do
    let mut w : Array UInt32 := Array.mkEmpty 64
    for t in [0:16] do
      w := w.push (be32 data (blk * 64 + t * 4))
    for t in [16:64] do
      let x := w[t-15]!
      let y := w[t-2]!
      let s0 := rotr32 x 7 ^^^ rotr32 x 18 ^^^ (x >>> 3)
      let s1 := rotr32 y 17 ^^^ rotr32 y 19 ^^^ (y >>> 10)
      w := w.push (w[t-16]! + s0 + w[t-7]! + s1)
    let mut a := h[0]!
    let mut b := h[1]!
    let mut c := h[2]!
    let mut d := h[3]!
    let mut e := h[4]!
    let mut f := h[5]!
    let mut g := h[6]!
    let mut hh := h[7]!
    for t in [0:64] do
      let S1 := rotr32 e 6 ^^^ rotr32 e 11 ^^^ rotr32 e 25
      let ch := (e &&& f) ^^^ ((~~~e) &&& g)
      let t1 := hh + S1 + ch + K256[t]! + w[t]!
      let S0 := rotr32 a 2 ^^^ rotr32 a 13 ^^^ rotr32 a 22
      let maj := (a &&& b) ^^^ (a &&& c) ^^^ (b &&& c)
      let t2 := S0 + maj
      hh := g; g := f; f := e; e := d + t1
      d := c; c := b; b := a; a := t1 + t2
    h := #[h[0]! + a, h[1]! + b, h[2]! + c, h[3]! + d,
           h[4]! + e, h[5]! + f, h[6]! + g, h[7]! + hh]
  return wordsToBytes h

/-! ### SHA-1 -/

def sha1 (msg : ByteArray) : ByteArray := Id.run do
  let data := pad msg
  let mut h : Array UInt32 := #[0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476, 0xC3D2E1F0]
  for blk in [0:data.size / 64] do
    let mut w : Array UInt32 := Array.mkEmpty 80
    for t in [0:16] do
      w := w.push (be32 data (blk * 64 + t * 4))
    for t in [16:80] do
      w := w.push (rotl32 (w[t-3]! ^^^ w[t-8]! ^^^ w[t-14]! ^^^ w[t-16]!) 1)
    let mut a := h[0]!
    let mut b := h[1]!
    let mut c := h[2]!
    let mut d := h[3]!
    let mut e := h[4]!
    for t in [0:80] do
      let (f, k) : UInt32 × UInt32 :=
        if t < 20 then ((b &&& c) ||| ((~~~b) &&& d), 0x5A827999)
        else if t < 40 then (b ^^^ c ^^^ d, 0x6ED9EBA1)
        else if t < 60 then ((b &&& c) ||| (b &&& d) ||| (c &&& d), 0x8F1BBCDC)
        else (b ^^^ c ^^^ d, 0xCA62C1D6)
      let tmp := rotl32 a 5 + f + e + k + w[t]!
      e := d; d := c; c := rotl32 b 30; b := a; a := tmp
    h := #[h[0]! + a, h[1]! + b, h[2]! + c, h[3]! + d, h[4]! + e]
  return wordsToBytes h

/-! ### HMAC (RFC 2104), generic in the hash -/

def hmac (hash : ByteArray → ByteArray) (key msg : ByteArray) (blockSize : Nat := 64) :
    ByteArray := Id.run do
  let key := if key.size > blockSize then hash key else key
  let mut k := key
  while k.size < blockSize do
    k := k.push 0
  let mut ipad := ByteArray.empty
  let mut opad := ByteArray.empty
  for i in [0:blockSize] do
    ipad := ipad.push (k.get! i ^^^ 0x36)
    opad := opad.push (k.get! i ^^^ 0x5c)
  return hash (opad ++ hash (ipad ++ msg))

def hmacSha256 (key msg : ByteArray) : ByteArray := hmac sha256 key msg
def hmacSha1 (key msg : ByteArray) : ByteArray := hmac sha1 key msg

/-! ### Hex and Base64 -/

def toHex (b : ByteArray) : String := Id.run do
  let digits := "0123456789abcdef".toList.toArray
  let mut s := ""
  for x in b.toList do
    s := s.push digits[(x >>> 4).toNat]!
    s := s.push digits[(x &&& 15).toNat]!
  return s

def sha256Hex (s : String) : String := toHex (sha256 s.toUTF8)
def sha1Hex (s : String) : String := toHex (sha1 s.toUTF8)

private def b64Table : Array Char :=
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/".toList.toArray

def base64Encode (data : ByteArray) : String := Id.run do
  let n := data.size
  let mut s := ""
  for k in [0:(n + 2) / 3] do
    let i := 3 * k
    let b0 := (data.get! i).toNat
    let b1 := if i + 1 < n then (data.get! (i+1)).toNat else 0
    let b2 := if i + 2 < n then (data.get! (i+2)).toNat else 0
    let v := (b0 <<< 16) ||| (b1 <<< 8) ||| b2
    s := s.push b64Table[(v >>> 18) &&& 63]!
    s := s.push b64Table[(v >>> 12) &&& 63]!
    s := s.push (if i + 1 < n then b64Table[(v >>> 6) &&& 63]! else '=')
    s := s.push (if i + 2 < n then b64Table[v &&& 63]! else '=')
  return s

private def b64Val (c : Char) : Option Nat :=
  if 'A' ≤ c ∧ c ≤ 'Z' then some (c.toNat - 'A'.toNat)
  else if 'a' ≤ c ∧ c ≤ 'z' then some (c.toNat - 'a'.toNat + 26)
  else if '0' ≤ c ∧ c ≤ '9' then some (c.toNat - '0'.toNat + 52)
  else if c = '+' then some 62
  else if c = '/' then some 63
  else none

/-- Decode standard Base64 (padding optional); `none` on invalid input. -/
def base64Decode (s : String) : Option ByteArray := do
  let cs := s.toList.filter (· != '=')
  let vals ← (cs.mapM b64Val)
  let vs := vals.toArray
  let n := vs.size
  if n % 4 == 1 then none
  let mut out := ByteArray.empty
  for k in [0:(n + 3) / 4] do
    let i := 4 * k
    let v0 := vs[i]!
    let v1 := vs[i+1]!
    let v2 := if i + 2 < n then vs[i+2]! else 0
    let v3 := if i + 3 < n then vs[i+3]! else 0
    let w := (v0 <<< 18) ||| (v1 <<< 12) ||| (v2 <<< 6) ||| v3
    out := out.push ((w >>> 16) &&& 255).toUInt8
    if i + 2 < n then out := out.push ((w >>> 8) &&& 255).toUInt8
    if i + 3 < n then out := out.push (w &&& 255).toUInt8
  return out

end Crypto
