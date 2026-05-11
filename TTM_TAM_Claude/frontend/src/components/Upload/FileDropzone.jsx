import { useDropzone } from 'react-dropzone';
import { UploadCloud, FileSpreadsheet, X, CheckCircle2 } from 'lucide-react';

/**
 * 3 fayl üçün ayrıca drop zonu
 */
export default function FileDropzone({ files, onChange, label, fileType }) {
  const file = files[fileType];

  const { getRootProps, getInputProps, isDragActive } = useDropzone({
    accept: {
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet': ['.xlsx'],
      'application/vnd.ms-excel': ['.xls'],
      'text/csv': ['.csv'],
    },
    maxFiles: 1,
    onDrop: (accepted) => {
      if (accepted[0]) onChange({ ...files, [fileType]: accepted[0] });
    },
  });

  const remove = (e) => {
    e.stopPropagation();
    const c = { ...files };
    delete c[fileType];
    onChange(c);
  };

  return (
    <div
      {...getRootProps()}
      className={`relative border-2 border-dashed rounded-card p-7 cursor-pointer
                  transition-all duration-200 ${
        file
          ? 'border-forest-500 bg-forest-500/5'
          : isDragActive
          ? 'border-gold-500 bg-gold-50'
          : 'border-navy-200 bg-cream-50 hover:border-navy-400 hover:bg-cream-100'
      }`}
    >
      <input {...getInputProps()} />

      {file ? (
        <div className="flex items-start gap-4">
          <div className="w-12 h-12 rounded-soft bg-forest-500/10 flex items-center justify-center shrink-0">
            <CheckCircle2 size={24} className="text-forest-600" />
          </div>
          <div className="flex-1 min-w-0">
            <div className="ed-eyebrow text-forest-600 mb-1">{label} • SEÇİLDİ</div>
            <div className="font-medium text-navy-900 truncate">{file.name}</div>
            <div className="text-sm text-navy-500 font-mono mt-1">
              {(file.size / 1024).toFixed(0)} KB
            </div>
          </div>
          <button onClick={remove} className="p-2 hover:bg-white rounded-soft text-navy-500 hover:text-red-600">
            <X size={20} />
          </button>
        </div>
      ) : (
        <div className="text-center py-2">
          <div className="inline-flex w-14 h-14 rounded-soft bg-navy-100 items-center justify-center mb-4">
            <FileSpreadsheet size={26} className="text-navy-600" />
          </div>
          <div className="ed-eyebrow text-gold-600 mb-2">{label}</div>
          <div className="text-base text-navy-700 mb-1">
            {isDragActive ? 'Faylı buraxın...' : 'Excel faylını sürükləyin'}
          </div>
          <div className="text-sm text-navy-500">
            və ya <span className="text-gold-600 underline">seçmək üçün klikləyin</span>
          </div>
        </div>
      )}
    </div>
  );
}
