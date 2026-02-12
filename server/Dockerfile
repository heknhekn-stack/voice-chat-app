FROM node:18-alpine

WORKDIR /app

# نسخ ملفات الـ dependencies
COPY package*.json ./
RUN npm ci --only=production

# نسخ باقي الملفات
COPY . .

# إنشاء مستخدم غير root
RUN addgroup -g 1001 -S nodejs
RUN adduser -S nodejs -u 1001
USER nodejs

EXPOSE 8080

CMD ["node", "index.js"]