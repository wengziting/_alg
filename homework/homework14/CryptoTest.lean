import Crypto
open Crypto

def hexVal (c : Char) : Nat := if c.isDigit then c.toNat - 48 else c.toNat - 87

def fromHex (s : String) : ByteArray := Id.run do
  let cs := s.trim.toList.toArray
  let mut out := ByteArray.empty
  for i in [0:cs.size / 2] do
    out := out.push (hexVal cs[2*i]! * 16 + hexVal cs[2*i+1]!).toUInt8
  return out

/-- Reads one hex-encoded message per line; prints
`sha256 sha1 hmac-sha256 hmac-sha1 base64 roundtrip-ok` (HMAC key = "secret-key"). -/
def main : IO Unit := do
  let stdin ← IO.getStdin
  let key := "secret-key".toUTF8
  let mut line ← stdin.getLine
  while line != "" do
    let data := fromHex line
    let b64 := base64Encode data
    let rt := match base64Decode b64 with
      | some d => d.toList == data.toList
      | none => false
    IO.println s!"{toHex (sha256 data)} {toHex (sha1 data)} {toHex (hmacSha256 key data)} {toHex (hmacSha1 key data)} {b64} {rt}"
    line ← stdin.getLine
