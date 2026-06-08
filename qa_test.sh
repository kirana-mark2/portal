#!/bin/bash
set -e

echo "=== LOGIN ==="
TOKEN=$(curl -s -X POST http://localhost:10010/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"mad ded","password":"password123"}' | python3 -c "import sys,json; print(json.load(sys.stdin)['access_token'])")
echo "Token: ${TOKEN:0:30}..."

echo ""
echo "=== LIST ARTICLES ==="
curl -s -H "Authorization: Bearer $TOKEN" http://localhost:10010/api/articles/ | python3 -c "
import sys,json
data=json.load(sys.stdin)
print(f'Jumlah: {len(data)}')
for a in data:
    print(f'  [{a[\"id\"]}] {a[\"title\"]}')
"

echo ""
echo "=== CREATE ARTICLE ==="
curl -s -X POST http://localhost:10010/api/articles/ \
  -H "Authorization: Bearer $TOKEN" \
  -F "title=Artikel Test" -F "content=Isi test" | python3 -c "
import sys,json
d=json.load(sys.stdin)
print(f'Created: id={d[\"id\"]}, title={d[\"title\"]}')
"

echo ""
echo "=== UPDATE ARTICLE 1 ==="
curl -s -X PUT http://localhost:10010/api/articles/1 \
  -H "Authorization: Bearer $TOKEN" \
  -F "title=Updated Title" -F "content=Updated content" | python3 -c "
import sys,json
d=json.load(sys.stdin)
print(f'Updated: id={d[\"id\"]}, title={d[\"title\"]}')
"

echo ""
echo "=== SEARCH ==="
curl -s "http://localhost:10010/api/articles/search?q=Test" | python3 -c "
import sys,json
data=json.load(sys.stdin)
print(f'Hasil search: {len(data)} artikel')
for a in data:
    print(f'  [{a[\"id\"]}] {a[\"title\"]}')
"

echo ""
echo "=== DELETE LAST ==="
LAST_ID=$(curl -s -H "Authorization: Bearer $TOKEN" http://localhost:10010/api/articles/ | python3 -c "import sys,json; data=json.load(sys.stdin); print(data[-1]['id'])")
echo "Deleting article $LAST_ID"
curl -s -X DELETE http://localhost:10010/api/articles/$LAST_ID \
  -H "Authorization: Bearer $TOKEN" -w "\nHTTP Status: %{http_code}\n"

echo ""
echo "=== FINAL LIST ==="
curl -s -H "Authorization: Bearer $TOKEN" http://localhost:10010/api/articles/ | python3 -c "
import sys,json
data=json.load(sys.stdin)
print(f'Jumlah: {len(data)}')
for a in data:
    print(f'  [{a[\"id\"]}] {a[\"title\"]}')
"

echo ""
echo "=== UI PAGES ==="
for page in / /login /dashboard /about /contact /docs; do
  CODE=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:10010$page)
  echo "  $page → $CODE"
done

echo ""
echo "=== STATIC CSS ==="
CODE=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:10010/static/tailwind.css)
echo "  /static/tailwind.css → $CODE"

echo ""
echo "✅ QA SELESAI"
