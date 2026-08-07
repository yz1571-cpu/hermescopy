# WeChat File Paths Reference

## xwechat_files structure

Two accounts observed:
- `wxid_xigzoggmxf3r22_e047` (primary work account)
- `wxid_riz2junc412f11_27e4`

### File transfers (accessible)
```
C:\Users\china\xwechat_files\<wxid>\msg\file\YYYY-MM\<filename>.<ext>
```
Common file types: .docx, .xlsx, .pdf, .m4a (audio), .pptx

### Attachments (mostly images as encrypted .dat)
```
C:\Users\china\xwechat_files\<wxid>\msg\attach\<hash>\YYYY-MM\Img\<file>.dat
```
These are encrypted thumbnails — not usable without decryption.

### Nested attachments (xlsx/docx in message attachments)
```
C:\Users\china\xwechat_files\<wxid>\msg\attach\<hash>\YYYY-MM\Rec\<hash>\F\<n>\<filename>
```
Example: P4 template xlsx files found at:
```
.../Rec/38b1acfeada5168f/F/1/0706-Mentorship...xlsx
.../Rec/38b1acfeada5168f/F/2/0706-2026 P4...xlsx
```

### Voice messages (encrypted, NOT accessible)
Voice messages in WeChat are stored as encrypted .silk/.dat files in the database (SQLCipher encrypted). PyWxDump is deprecated due to legal risks. No decryption path available.

### Video files
```
C:\Users\china\xwechat_files\<wxid>\msg\video\YYYY-MM\
```

## Key finding patterns
- Audio recordings from contacts → `msg/file/YYYY-MM/*.m4a`
- Document templates/attachments → `msg/attach/<hash>/.../Rec/.../F/<n>/`
- Images → encrypted, inaccessible
