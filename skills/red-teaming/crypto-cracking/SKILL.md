---
name: crypto-cracking
description: 密码学实战破解 — RSA常见错误(小e/共模/Wiener/广播攻击)、AES Padding Oracle、XOR/移位密码、哈希碰撞。纯Python实现，CTF必备。
tags: [crypto, rsa, aes, padding-oracle, hash, ctf, python, crack]
---

# 密码学实战破解 (2024-2025)

## Tool Arsenal
```bash
pip install pycryptodome sympy gmpy2 hashlib
# RsaCtfTool: git clone https://github.com/RsaCtfTool/RsaCtfTool
# hashcat / john (already installed)
# Sage (for advanced math): Docker or WSL
```

---

## 1. RSA 常见攻击

### 小指数攻击 (Small e)
```python
# When e=3 and m^3 < n, ciphertext = m^3 (no modular reduction)
# Just take cube root
from gmpy2 import iroot

c = ciphertext  # c = m^3
n = modulus
m, is_perfect = iroot(c, 3)
if is_perfect:
    print(f"Plaintext: {bytes.fromhex(hex(m)[2:])}")

# For e=5, try 5th root
m, is_perfect = iroot(c, 5)
```

### 共模攻击 (Common Modulus)
```python
# Same n, different e1/e2, same message m
# c1 = m^e1 mod n, c2 = m^e2 mod n
# If gcd(e1, e2) = 1, then m = c1^s1 * c2^s2 mod n
from sympy import gcdex

def common_modulus(n, e1, e2, c1, c2):
    _, s1, s2 = gcdex(e1, e2)  # s1*e1 + s2*e2 = 1
    
    if s1 < 0:
        c1 = pow(c1, -1, n)
        s1 = -s1
    if s2 < 0:
        c2 = pow(c2, -1, n)
        s2 = -s2
    
    m = (pow(c1, s1, n) * pow(c2, s2, n)) % n
    return m

m = common_modulus(n, e1, e2, c1, c2)
print(bytes.fromhex(hex(m)[2:]))
```

### Wiener's Attack (small d)
```python
# When d < n^0.25, continued fraction reveals d
from sympy.ntheory.continued_fraction import continued_fraction_periodic
from sympy import Rational

def wiener_attack(e, n):
    frac = Rational(e, n)
    cf = continued_fraction_periodic(frac)
    
    for i in range(1, len(cf)):
        # Compute convergent p_i/q_i
        p, q = cf[i], cf[i-1]  # simplified
        # Check if q is valid d
        if (e * q - 1) % p == 0:
            phi = (e * q - 1) // p
            # Solve: n = p*q, phi = (p-1)(q-1)
            # p+q = n - phi + 1
            s = n - phi + 1
            # p,q are roots of x^2 - sx + n = 0
            discriminant = s*s - 4*n
            if discriminant >= 0:
                d = q
                return d
    return None

d = wiener_attack(e, n)
m = pow(c, d, n)
```

### Broadcast Attack (Hastad's)
```python
# Same message sent to k recipients with e=k, different n_i
# Use Chinese Remainder Theorem
from sympy.ntheory.modular import crt

def broadcast_attack(ciphertexts, moduli, e):
    # c_i = m^e mod n_i
    # CRT gives m^e mod (n_1 * n_2 * ... * n_k)
    m_e, _ = crt(moduli, ciphertexts)
    
    # Take e-th root
    m, is_perfect = iroot(m_e, e)
    if is_perfect:
        return m
    return None

m = broadcast_attack([c1, c2, c3], [n1, n2, n3], 3)
```

### Coppersmith's Attack (partial knowledge)
```python
# Known high bits of p or small difference between p and q
# Use Sage or custom implementation
# RsaCtfTool handles this:
# python3 RsaCtfTool.py --attack coppersmith --n N --e 65537 --c C
```

---

## 2. AES Padding Oracle

```python
import requests

def padding_oracle_attack(ciphertext, block_size=16):
    """
    Server returns different responses for:
    - Valid padding (decryption succeeded)
    - Invalid padding (decryption failed)
    """
    plaintext = b""
    blocks = [ciphertext[i:i+block_size] for i in range(0, len(ciphertext), block_size)]
    
    for block_idx in range(1, len(blocks)):
        prev_block = bytearray(blocks[block_idx - 1])
        current_block = blocks[block_idx]
        intermediate = bytearray(block_size)
        
        for byte_pos in range(block_size - 1, -1, -1):
            padding_value = block_size - byte_pos
            
            for guess in range(256):
                # Craft modified previous block
                modified = bytearray(prev_block)
                modified[byte_pos] = guess
                
                # Set already-found padding bytes
                for i in range(byte_pos + 1, block_size):
                    modified[i] = intermediate[i] ^ padding_value
                
                # Send to server
                test_ct = bytes(modified) + current_block
                response = requests.post(url, data=test_ct)
                
                if response.status_code == 200:  # Valid padding
                    intermediate[byte_pos] = guess ^ padding_value
                    break
            
            # Adjust for next iteration
            padding_value += 1
        
        # XOR intermediate with original prev_block to get plaintext
        plain_block = bytes(intermediate[i] ^ prev_block[i] for i in range(block_size))
        plaintext += plain_block
    
    return plaintext
```

---

## 3. XOR / Shift Cipher Cracking

### XOR with Known Plaintext
```python
def xor_crack(ciphertext, known_plaintext):
    # key[i] = ciphertext[i] ^ known_plaintext[i]
    key = bytes(c ^ p for c, p in zip(ciphertext, known_plaintext))
    
    # Check if key repeats
    for key_len in range(1, len(key) // 2):
        candidate = key[:key_len]
        if all(key[i] == candidate[i % key_len] for i in range(len(key))):
            return candidate
    
    return key

# Decrypt with found key
def xor_decrypt(ciphertext, key):
    return bytes(c ^ key[i % len(key)] for i, c in enumerate(ciphertext))
```

### Frequency Analysis (substitution cipher)
```python
from collections import Counter

def frequency_attack(ciphertext):
    # English letter frequencies
    english_freq = {'e': 12.7, 't': 9.1, 'a': 8.2, 'o': 7.5, 'i': 7.0,
                    'n': 6.7, 's': 6.3, 'h': 6.1, 'r': 6.0, 'd': 4.3}
    
    # Count ciphertext frequencies
    counts = Counter(c.lower() for c in ciphertext if c.isalpha())
    total = sum(counts.values())
    
    # Map most frequent cipher chars to most frequent plain chars
    sorted_cipher = sorted(counts.items(), key=lambda x: -x[1])
    sorted_plain = sorted(english_freq.items(), key=lambda x: -x[1])
    
    mapping = {}
    for (cipher_char, _), (plain_char, _) in zip(sorted_cipher, sorted_plain):
        mapping[cipher_char] = plain_char
    
    # Apply mapping
    plaintext = ''.join(mapping.get(c.lower(), c) for c in ciphertext)
    return plaintext
```

---

## 4. Hash Cracking

### Hashcat Advanced Usage
```bash
# Identify hash type
hashid <hash>

# Common modes:
# -m 0    MD5
# -m 100  SHA1
# -m 1400 SHA256
# -m 1800 SHA512
# -m 3200 bcrypt
# -m 1000 NTLM (Windows)
# -m 13100 Kerberos 5 TGS-REP (Kerberoasting)

# Rule-based attack (wordlist + mutations)
hashcat -m 1000 hashes.txt rockyou.txt -r rules/best64.rule

# Mask attack (pattern-based)
hashcat -m 1000 hashes.txt -a 3 "?u?l?l?l?l?l?l?d?d"
# ?u=uppercase, ?l=lowercase, ?d=digit, ?s=special

# Hybrid (wordlist + mask)
hashcat -m 1000 hashes.txt -a 6 wordlist.txt "?d?d?d"

# Rainbow tables (precomputed)
# Download from: https://crackstation.net/buy-crackstation-lib/
hashcat -m 1000 hashes.txt rainbow_table.hcchr
```

### John the Ripper
```bash
# Auto-detect hash type
john hashes.txt --wordlist=rockyou.txt

# Specific format
john --format=raw-sha256 hashes.txt --wordlist=rockyou.txt

# Incremental mode (brute force)
john --incremental hashes.txt

# Extract hashes from files
zip2john encrypted.zip > hash.txt
rar2john encrypted.rar > hash.txt
pdf2john encrypted.pdf > hash.txt
ssh2john id_rsa > hash.txt
```

---

## 5. Advanced Crypto Attacks

### CBC Bit Flipping
```python
# In CBC mode: P_i = D(C_i) XOR C_{i-1}
# Flipping bit in C_{i-1} flips same bit in P_i
# Useful when you control ciphertext and server decrypts

def cbc_bit_flip(ciphertext, block_idx, byte_idx, flip_mask):
    """
    Flip bits in plaintext by modifying previous ciphertext block
    block_idx: which plaintext block to affect (0-indexed)
    byte_idx: which byte within block
    flip_mask: XOR mask (e.g., 0x01 to flip LSB)
    """
    ct = bytearray(ciphertext)
    # Modify previous block
    prev_block_start = block_idx * 16
    ct[prev_block_start + byte_idx] ^= flip_mask
    return bytes(ct)
```

### Length Extension Attack
```python
# For hash(key || message), if you know hash and message length,
# you can compute hash(key || message || padding || extension)
# without knowing the key

# Tool: hash_extender
# https://github.com/iagox86/hash_extender
# ./hash_extender -f sha256 -d "message" -s HASH -a "&admin=true" -l 16

# Or Python implementation using hashpumpy
import hashpumpy

original_hash = "abc123..."
original_data = "user=guest"
append_data = "&admin=true"
key_length = 16  # guessed or known

new_hash, new_data = hashpumpy.hashpump(
    original_hash, original_data, append_data, key_length
)
# Send new_data + new_hash to server
```

---

## 6. CTF Crypto Checklist

```
1. Identify cipher type (RSA/AES/DES/XOR/custom)
2. Check for common weaknesses:
   - RSA: small e, small d, common modulus, factoring (factordb.com)
   - AES: ECB penguin, padding oracle, key reuse
   - XOR: known plaintext, frequency analysis
3. Use RsaCtfTool for RSA: python3 RsaCtfTool.py --attack all
4. Check if hash is crackable: hashcat/john
5. Look for implementation bugs (timing, error messages)
6. If custom crypto, analyze algorithm step-by-step
7. Use CyberChef for quick transformations: https://gchq.github.io/CyberChef/
```

---

## Pitfalls
- RSA大数运算用gmpy2，Python原生int太慢
- Padding oracle需要服务器区分"padding错误"和"解密错误"
- 频率分析对短文本不准确
- hashcat的-m参数必须准确，否则会误判
- CBC bit flipping会破坏前一块，只能控制后续块
- Wiener攻击只在d < n^0.25时有效
- 共模攻击要求gcd(e1, e2) = 1
