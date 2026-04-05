#!/bin/bash

# Script de verificación para Flutter Web en Vercel
# Uso: ./check_web_compatibility.sh

echo "🔍 Verificando compatibilidad con Flutter Web..."
echo ""

# Color codes
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Variables
issues_found=0
warnings_found=0

echo "📦 Paso 1: Verificando dependencias problemáticas..."
echo ""

# Verificar qr_code_scanner_plus
if grep -q "qr_code_scanner_plus" pubspec.yaml; then
    echo -e "${YELLOW}⚠️  qr_code_scanner_plus encontrada${NC}"
    echo "   → Solución: Hacer condicional solo para Android/iOS"
    ((warnings_found++))
fi

# Verificar permission_handler
if grep -q "permission_handler" pubspec.yaml; then
    echo -e "${YELLOW}⚠️  permission_handler encontrada${NC}"
    echo "   → Solución: No es necesaria en web, hacer condicional"
    ((warnings_found++))
fi

# Verificar open_file
if grep -q "open_file" pubspec.yaml; then
    echo -e "${YELLOW}⚠️  open_file encontrada${NC}"
    echo "   → Solución: Reemplazar por url_launcher en web"
    ((warnings_found++))
fi

# Verificar qr_code_scanner_plus en código
if grep -r "qr_code_scanner" lib/ 2>/dev/null | grep -v "qr_flutter"; then
    echo -e "${RED}❌ Uso de qr_code_scanner_plus en código${NC}"
    ((issues_found++))
fi

echo ""
echo "✅ Paso 2: Verificando archivos de configuración..."
echo ""

# Verificar vercel.json
if [ -f "vercel.json" ]; then
    echo -e "${GREEN}✓ vercel.json encontrado${NC}"
else
    echo -e "${RED}✗ vercel.json NO encontrado${NC}"
    ((issues_found++))
fi

# Verificar .vercelignore
if [ -f ".vercelignore" ]; then
    echo -e "${GREEN}✓ .vercelignore encontrado${NC}"
else
    echo -e "${RED}✗ .vercelignore NO encontrado${NC}"
    ((issues_found++))
fi

echo ""
echo "📂 Paso 3: Verificando estructura web..."
echo ""

if [ -d "web" ]; then
    echo -e "${GREEN}✓ Carpeta web/ existe${NC}"
    
    if [ -f "web/index.html" ]; then
        echo -e "${GREEN}✓ web/index.html existe${NC}"
    else
        echo -e "${RED}✗ web/index.html NO existe${NC}"
        ((issues_found++))
    fi
else
    echo -e "${RED}✗ Carpeta web/ NO existe${NC}"
    ((issues_found++))
fi

echo ""
echo "🔧 Paso 4: Integridad de pubspec.yaml..."
echo ""

if grep -q "flutter:" pubspec.yaml; then
    echo -e "${GREEN}✓ pubspec.yaml parece válido${NC}"
else
    echo -e "${RED}✗ pubspec.yaml podría estar corrupto${NC}"
    ((issues_found++))
fi

echo ""
echo "════════════════════════════════════════"
if [ $issues_found -eq 0 ] && [ $warnings_found -eq 0 ]; then
    echo -e "${GREEN}✅ ¡Todo listo para desplegar en Vercel!${NC}"
elif [ $issues_found -eq 0 ]; then
    echo -e "${YELLOW}⚠️  $warnings_found advertencias encontradas${NC}"
    echo "   Ver guía en DEPLOYMENT_GUIDE.md para resolverlas"
else
    echo -e "${RED}❌ $issues_found problemas encontrados${NC}"
    echo "   Ver guía en DEPLOYMENT_GUIDE.md para resolverlas"
fi
echo "════════════════════════════════════════"

echo ""
echo "📋 Próximos pasos:"
echo "1. Revisar y ajustar dependencias incompatibles con web"
echo "2. Probar: flutter build web --release"
echo "3. Subir a GitHub"
echo "4. Desplegar en Vercel: vercel"
