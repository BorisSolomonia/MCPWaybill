FROM node:18-alpine

WORKDIR /app

# Copy package files
COPY package*.json ./

# Install production dependencies
RUN npm ci --production --silent

# Copy built files and config
COPY dist ./dist
COPY config ./config

# Create logs directory
RUN mkdir -p logs

# Set environment
ENV NODE_ENV=production

# Run server
CMD ["node", "dist/index.js"]
