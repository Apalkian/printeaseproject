/// Shop-specific settings. Edit these values for your own shop.
class AppConfig {
  static const shopName = 'PrintEase Printing Shop';
  static const shopAddress = 'Matina Avenue, Davao City, Philippines';
  static const shopHours = 'Mon–Sat, 8:00 AM – 6:00 PM';
  static const gcashNumber = '0963 919 2933';
  static const gcashName = 'KIAN LOUI ALLEN APAL';
  static const maxFileBytes = 10 * 1024 * 1024; // 10 MB
  static const allowedExtensions = [
  'pdf', 'doc', 'docx', 'xls', 'xlsx', 'csv',
  'ppt', 'pptx', 'txt', 'jpg', 'jpeg', 'png'
];

  // Cloudinary (file uploads). Unsigned upload preset.
  static const cloudinaryCloudName = 'ikz18mzw';
  static const cloudinaryUploadPreset = 'Printing';
}
