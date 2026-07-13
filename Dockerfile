FROM node:24.18.0-alpine

LABEL org.opencontainers.image.source=https://github.com/gergosofalvi/socket.io-Server

WORKDIR /app

COPY package*.json ./
RUN npm install

COPY . .

EXPOSE 3155

CMD ["node", "server.js"]
