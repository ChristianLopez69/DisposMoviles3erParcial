import 'dotenv/config';
import express from 'express';
import multer from 'multer';
import { GoogleGenAI } from '@google/genai';

const { GEMINI_API_KEY, GEMINI_MODEL = 'gemini-3.8-flash' } = process.env;
const PORT = Number(process.env.PORT ?? 3000);

if (!GEMINI_API_KEY) {
  throw new Error('Falta GEMINI_API_KEY en backend/.env');
}

const ai = new GoogleGenAI({ apiKey: GEMINI_API_KEY });
const app = express();
const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 10 * 1024 * 1024 },
  fileFilter: (_req, file, callback) => {
    if (!file.mimetype.startsWith('image/')) {
      callback(new Error('El archivo debe ser una imagen.'));
      return;
    }
    callback(null, true);
  },
});

app.post('/api/reports/analyze', upload.single('image'), async (req, res) => {
  if (!req.file) {
    return res.status(400).json({ error: 'Falta el archivo image.' });
  }

  const location = String(req.body.location ?? '').slice(0, 300);
  const context = String(req.body.context ?? '').slice(0, 500);
  const prompt = `
Analiza esta fotografía de un posible problema universitario.
Ubicación: ${location || 'No especificada'}.
Contexto: ${context || 'No especificado'}.
Devuelve únicamente JSON con estos campos:
{
  "title": "título breve",
  "category": "Infraestructura, Eléctrico, Limpieza, Mobiliario, Equipos/TI, Seguridad u Otro",
  "urgency": "BAJA, MEDIA, ALTA o CRITICA",
  "technicalDescription": "descripción técnica breve"
}
No afirmes como seguro lo que no se pueda observar en la imagen.
`;

  try {
    const result = await ai.models.generateContent({
      model: GEMINI_MODEL,
      contents: [
        {
          inlineData: {
            mimeType: req.file.mimetype,
            data: req.file.buffer.toString('base64'),
          },
        },
        { text: prompt },
      ],
      config: { responseMimeType: 'application/json' },
    });

    const analysis = JSON.parse(result.text ?? '{}');
    const fields = ['title', 'category', 'urgency', 'technicalDescription'];

    if (fields.some((field) => typeof analysis[field] !== 'string' || !analysis[field].trim())) {
      return res.status(502).json({ error: 'Gemini devolvió campos incompletos.' });
    }

    return res.json(analysis);
  } catch (error) {
    console.error('Error analizando imagen:', error.message);
    return res.status(502).json({ error: 'No se pudo analizar la imagen.' });
  }
});

app.use((error, _req, res, _next) => {
  console.error('Error de solicitud:', error.message);
  const status = error instanceof multer.MulterError ? 413 : 400;
  res.status(status).json({ error: 'No se pudo procesar la imagen.' });
});

app.listen(PORT, '0.0.0.0', () => {
  console.log(`Backend escuchando en el puerto ${PORT}`);
});