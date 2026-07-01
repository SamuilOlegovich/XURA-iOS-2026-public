// Pure Swift RIPEMD-160 implementation (used for XRP address derivation)
import Foundation

struct RIPEMD160 {
    static func hash(_ input: [UInt8]) -> [UInt8] {
        var ctx = Context()
        ctx.update(input)
        return ctx.finalize()
    }

    private struct Context {
        var h: (UInt32, UInt32, UInt32, UInt32, UInt32) = (0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476, 0xC3D2E1F0)
        var buf: [UInt8] = []
        var count: UInt64 = 0

        mutating func update(_ data: [UInt8]) {
            buf.append(contentsOf: data)
            count += UInt64(data.count)
            while buf.count >= 64 {
                compress(Array(buf.prefix(64)))
                buf.removeFirst(64)
            }
        }

        mutating func finalize() -> [UInt8] {
            var temp = buf
            let bitCount = count * 8
            temp.append(0x80)
            while (temp.count % 64) != 56 { temp.append(0) }
            for i in 0..<8 { temp.append(UInt8((bitCount >> (8 * i)) & 0xFF)) }
            compress(Array(temp.prefix(64)))
            if temp.count > 64 { compress(Array(temp.suffix(64))) }
            var out = [UInt8]()
            for w in [h.0, h.1, h.2, h.3, h.4] {
                out += [UInt8(w & 0xFF), UInt8((w >> 8) & 0xFF),
                        UInt8((w >> 16) & 0xFF), UInt8((w >> 24) & 0xFF)]
            }
            return out
        }

        private mutating func compress(_ block: [UInt8]) {
            func load(_ i: Int) -> UInt32 {
                UInt32(block[i]) | UInt32(block[i+1]) << 8 |
                UInt32(block[i+2]) << 16 | UInt32(block[i+3]) << 24
            }
            var x = (0..<16).map { load($0 * 4) }
            var (al, bl, cl, dl, el) = h
            var (ar, br, cr, dr, er) = h

            func rol(_ v: UInt32, _ n: UInt32) -> UInt32 { (v << n) | (v >> (32 - n)) }
            func f0(_ b: UInt32,_ c: UInt32,_ d: UInt32) -> UInt32 { b ^ c ^ d }
            func f1(_ b: UInt32,_ c: UInt32,_ d: UInt32) -> UInt32 { (b & c) | (~b & d) }
            func f2(_ b: UInt32,_ c: UInt32,_ d: UInt32) -> UInt32 { (b | ~c) ^ d }
            func f3(_ b: UInt32,_ c: UInt32,_ d: UInt32) -> UInt32 { (b & d) | (c & ~d) }
            func f4(_ b: UInt32,_ c: UInt32,_ d: UInt32) -> UInt32 { b ^ (c | ~d) }

            let KL: [UInt32] = [0x00000000, 0x5A827999, 0x6ED9EBA1, 0x8F1BBCDC, 0xA953FD4E]
            let KR: [UInt32] = [0x50A28BE6, 0x5C4DD124, 0x6D703EF3, 0x7A6D76E9, 0x00000000]

            let RL: [Int] = [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,
                             7,4,13,1,10,6,15,3,12,0,9,5,2,14,11,8,
                             3,10,14,4,9,15,8,1,2,7,0,6,13,11,5,12,
                             1,9,11,10,0,8,12,4,13,3,7,15,14,5,6,2,
                             4,0,5,9,7,12,2,10,14,1,3,8,11,6,15,13]
            let RR: [Int] = [5,14,7,0,9,2,11,4,13,6,15,8,1,10,3,12,
                             6,11,3,7,0,13,5,10,14,15,8,12,4,9,1,2,
                             15,5,1,3,7,14,6,9,11,8,12,2,10,0,4,13,
                             8,6,4,1,3,11,15,0,5,12,2,13,9,7,10,14,
                             12,15,10,4,1,5,8,7,6,2,13,14,0,3,9,11]
            let SL: [UInt32] = [11,14,15,12,5,8,7,9,11,13,14,15,6,7,9,8,
                                 7,6,8,13,11,9,7,15,7,12,15,9,11,7,13,12,
                                 11,13,6,7,14,9,13,15,14,8,13,6,5,12,7,5,
                                 11,12,14,15,14,15,9,8,9,14,5,6,8,6,5,12,
                                 9,15,5,11,6,8,13,12,5,12,13,14,11,8,5,6]
            let SR: [UInt32] = [8,9,9,11,13,15,15,5,7,7,8,11,14,14,12,6,
                                 9,13,15,7,12,8,9,11,7,7,12,7,6,15,13,11,
                                 9,7,15,11,8,6,6,14,12,13,5,14,13,13,7,5,
                                 15,5,8,11,14,14,6,14,6,9,12,9,12,5,15,8,
                                 8,5,12,9,12,5,14,6,8,13,6,5,15,13,11,11]

            for i in 0..<80 {
                let r = i / 16
                let fl: (UInt32,UInt32,UInt32)->UInt32
                let fr: (UInt32,UInt32,UInt32)->UInt32
                switch r {
                case 0: fl = f0; fr = f4
                case 1: fl = f1; fr = f3
                case 2: fl = f2; fr = f2
                case 3: fl = f3; fr = f1
                default: fl = f4; fr = f0
                }
                var t = rol(al &+ fl(bl,cl,dl) &+ x[RL[i]] &+ KL[r], SL[i]) &+ el
                al = el; el = dl; dl = rol(cl, 10); cl = bl; bl = t
                t = rol(ar &+ fr(br,cr,dr) &+ x[RR[i]] &+ KR[r], SR[i]) &+ er
                ar = er; er = dr; dr = rol(cr, 10); cr = br; br = t
            }

            let t = h.1 &+ cl &+ dr
            h.1 = h.2 &+ dl &+ er; h.2 = h.3 &+ el &+ ar
            h.3 = h.4 &+ al &+ br; h.4 = h.0 &+ bl &+ cr; h.0 = t
        }
    }
}
