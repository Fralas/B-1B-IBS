// Cifratura: solo primitive di Windows (CNG). ECDH P-256 con chiave nuova a ogni collegamento + segreto del codice -> HKDF-SHA256 -> AES-256-GCM.
using System;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;

static class Cifra
{
    public static byte[] Caso(int n) { var b = new byte[n]; using (var r = new RNGCryptoServiceProvider()) r.GetBytes(b); return b; }
    public static byte[] Sha(byte[] a) { using (var h = new SHA256Cng()) return h.ComputeHash(a); }
    public static byte[] Mac(byte[] k, byte[] a) { using (var h = new HMACSHA256(k)) return h.ComputeHash(a); }
    public static byte[] Hkdf(byte[] sale, byte[] seme, string uso, int n)   // RFC 5869
    {
        var prk = Mac(sale, seme); var info = Encoding.ASCII.GetBytes(uso); var t = new byte[0]; var r = new byte[n];
        for (int p = 0, i = 1; p < n; i++) { t = Mac(prk, Comune.Unisci(t, info, new[] { (byte)i })); Buffer.BlockCopy(t, 0, r, p, Math.Min(t.Length, n - p)); p += t.Length; }
        return r;
    }
    static readonly byte[] testaPub = { 0x45, 0x43, 0x4B, 0x31, 32, 0, 0, 0 };   // BCRYPT_ECDH_PUBLIC_P256_MAGIC
    public sealed class Coppia : IDisposable
    {
        readonly ECDiffieHellmanCng e = new ECDiffieHellmanCng(256) { KeyDerivationFunction = ECDiffieHellmanKeyDerivationFunction.Hash, HashAlgorithm = CngAlgorithm.Sha256 }; public readonly byte[] Pub;
        public Coppia() { var b = e.PublicKey.ToByteArray(); if (b.Length != 72) throw new CryptographicException("ecdh"); Pub = Comune.Pezzo(b, 8, 64); }
        public byte[] Segreto(byte[] altra) { using (var p = ECDiffieHellmanCngPublicKey.FromByteArray(Comune.Unisci(testaPub, altra), CngKeyBlobFormat.EccPublicBlob)) return e.DeriveKeyMaterial(p); }   // Windows rifiuta i punti fuori curva
        public void Dispose() { e.Dispose(); }
    }

    // AES-256-GCM con bcrypt.dll. Il chiamante non riusa mai un contatore con la stessa chiave.
    public sealed class Gcm : IDisposable
    {
        [StructLayout(LayoutKind.Sequential)] struct Info { public int cbSize, ver; public IntPtr nonce; public int cbNonce; public IntPtr ad; public int cbAd; public IntPtr tag; public int cbTag; public IntPtr mac; public int cbMac, cbAAD; public long cbData; public int flags; }
        [DllImport("bcrypt.dll", CharSet = CharSet.Unicode)] static extern int BCryptOpenAlgorithmProvider(out IntPtr h, string id, string impl, int f);
        [DllImport("bcrypt.dll", CharSet = CharSet.Unicode)] static extern int BCryptSetProperty(IntPtr h, string p, byte[] v, int n, int f);
        [DllImport("bcrypt.dll")] static extern int BCryptGenerateSymmetricKey(IntPtr a, out IntPtr k, IntPtr o, int no, byte[] s, int n, int f);
        [DllImport("bcrypt.dll")] static extern int BCryptDestroyKey(IntPtr k);
        [DllImport("bcrypt.dll")] static extern int BCryptEncrypt(IntPtr k, IntPtr i, int ni, ref Info p, IntPtr iv, int niv, IntPtr o, int no, out int r, int f);
        [DllImport("bcrypt.dll")] static extern int BCryptDecrypt(IntPtr k, IntPtr i, int ni, ref Info p, IntPtr iv, int niv, IntPtr o, int no, out int r, int f);
        static IntPtr alg; static readonly object l = new object(); IntPtr k; public const int Firma = 16;
        static void Ok(int s) { if (s != 0) throw new CryptographicException("bcrypt 0x" + s.ToString("x8")); }
        public Gcm(byte[] chiave) { lock (l) if (alg == IntPtr.Zero) { IntPtr a; Ok(BCryptOpenAlgorithmProvider(out a, "AES", null, 0)); var m = Encoding.Unicode.GetBytes("ChainingModeGCM\0"); Ok(BCryptSetProperty(a, "ChainingMode", m, m.Length, 0)); alg = a; } Ok(BCryptGenerateSymmetricKey(alg, out k, IntPtr.Zero, 0, chiave, chiave.Length, 0)); }
        // testa = dati autenticati ma in chiaro; chiuso = testo cifrato + firma di 16 byte
        unsafe int Giro(bool cifra, ulong conta, byte[] testa, int nt, byte[] da, int p, int n, byte[] a, int q, byte[] firma, int pf)
        {
            var iv = new byte[12]; for (int i = 0; i < 8; i++) iv[4 + i] = (byte)(conta >> (56 - 8 * i)); int r; var vuoto = new byte[1];
            fixed (byte* piv = iv, pt = testa, pda = da.Length == 0 ? vuoto : da, pa = a.Length == 0 ? vuoto : a, pfi = firma)
            {
                var x = new Info { ver = 1, nonce = (IntPtr)piv, cbNonce = 12, ad = (IntPtr)pt, cbAd = nt, tag = (IntPtr)(pfi + pf), cbTag = Firma }; x.cbSize = Marshal.SizeOf(typeof(Info));
                return cifra ? BCryptEncrypt(k, (IntPtr)(pda + p), n, ref x, IntPtr.Zero, 0, (IntPtr)(pa + q), n, out r, 0) : BCryptDecrypt(k, (IntPtr)(pda + p), n, ref x, IntPtr.Zero, 0, (IntPtr)(pa + q), n, out r, 0);
            }
        }
        public byte[] Chiudi(ulong conta, byte[] testa, byte[] d) { var r = new byte[testa.Length + d.Length + Firma]; Buffer.BlockCopy(testa, 0, r, 0, testa.Length); Ok(Giro(true, conta, testa, testa.Length, d, 0, d.Length, r, testa.Length, r, testa.Length + d.Length)); return r; }
        public byte[] Apri(ulong conta, byte[] tutto, int nt) { int n = tutto.Length - nt - Firma; if (n < 0) return null; var r = new byte[n]; return Giro(false, conta, tutto, nt, tutto, nt, n, r, 0, tutto, nt + n) == 0 ? r : null; }
        public void Dispose() { if (k != IntPtr.Zero) { BCryptDestroyKey(k); k = IntPtr.Zero; } }
    }

    // Finestra contro le ripetizioni, come RFC 6479/WireGuard: 1024 pacchetti fuori ordine ammessi, nessuno due volte
    public sealed class Finestra
    {
        const int N = 1024; readonly bool[] v = new bool[N]; ulong max; public ulong Max { get { return max; } }
        public bool Nuovo(ulong c)
        {
            if (c == 0) return false; if (c > max) { ulong d = c - max; if (d >= N) Array.Clear(v, 0, N); else for (ulong i = 1; i <= d; i++) v[(max + i) % N] = false; max = c; v[c % N] = true; return true; }
            if (max - c >= N || v[c % N]) return false; v[c % N] = true; return true;
        }
    }
}
