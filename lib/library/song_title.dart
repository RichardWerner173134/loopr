final _fileExtension = RegExp(r'\.[A-Za-z0-9]{1,5}$');

String titleFromFileName(String fileName) =>
    fileName.trim().replaceFirst(_fileExtension, '').trim();
