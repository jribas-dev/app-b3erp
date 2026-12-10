#!/bin/bash

# --- Configurações da Aplicação ---
# Repositório Git da sua aplicação Next.js
GIT_REPO_URL="https://github.com/jribas-dev/app-b3erp.git"

# Diretório onde o repositório será clonado e atualizado
# (Pasta temporária para build)
REPO_DIR="/home/b3erp/web/app.b3erp.com.br/private/app-b3erp"

# Diretório final da sua aplicação em produção
# (Onde o HestiaCP/Nginx aponta)
PROD_DIR="/home/b3erp/web/app.b3erp.com.br/private/nodeapp"

# Nome que a sua aplicação terá no PM2
APP_NAME="app.b3erp.com.br"

# --- Início do Script de Deploy ---

# Garante que o script pare se algum comando falhar
set -e

echo "🚀 Iniciando o deploy da aplicação: $APP_NAME"

# 1. Preparação do Diretório do Repositório
if [ -d "$REPO_DIR" ]; then
  echo "🔷 Diretório do repositório encontrado. Atualizando o código-fonte..."
  cd "$REPO_DIR"
  git pull origin main
else
  echo "🔷 Clonando o repositório pela primeira vez..."
  git clone "$GIT_REPO_URL" "$REPO_DIR"
  cd "$REPO_DIR"
fi

# 2. Instalação das Dependências
echo "📦 Instalando dependências com npm..."
npm ci

# 3. Build da Aplicação Next.js
echo "🛠️  Gerando a build de produção do Next.js..."
npm run build

# 4. Parando a Aplicação Atual (se estiver rodando)
echo "🛑 Parando a versão atual da aplicação no PM2 (se existente)..."
# Usamos pm2 stop para uma para suave antes do reinicio.
pm2 stop "$APP_NAME" || true

# 5. Preparando o Diretório de Produção
echo "🧹 Limpando o diretório de produção (preservando arquivos de configuração)..."
# Remove o conteúdo antigo, exceto os arquivos de configuração essenciais.
# Usamos 'find' para uma remoção segura e explícita.
find "$PROD_DIR" -mindepth 1 -maxdepth 1 \
    -not -name "ecosystem.config.cjs" \
    -not -name ".env" \
    -not -name ".nvmrc" \
    -exec rm -rf {} +

echo "🚚 Copiando a nova build para o diretório de produção..."
# Copia os arquivos essenciais para uma aplicação Next.js em produção
cp -r "$REPO_DIR/.next" "$PROD_DIR/"
cp -r "$REPO_DIR/public" "$PROD_DIR/"
cp "$REPO_DIR/package.json" "$PROD_DIR/"
cp "$REPO_DIR/package-lock.json" "$PROD_DIR/"

# 6. Navega para o diretório de produção para instalar as dependências de produção
cd "$PROD_DIR"
echo "📦 CI Omit Dev dependencies..."
npm ci --omit=dev

# 7. Iniciando a Nova Versão da Aplicação com PM2
echo "▶️  Iniciando a nova versão da aplicação com PM2..."
pm2 restart "$APP_NAME" || { echo "Falha ao iniciar a aplicação no PM2."; exit 1; }

# Salva a lista de processos do PM2 para que reinicie com o servidor
pm2 save

echo "✅ Deploy da aplicação '$APP_NAME' concluído com sucesso!"
