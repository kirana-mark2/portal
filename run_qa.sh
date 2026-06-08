#!/bin/bash
BASE="http://localhost:10010"
PASS=0
FAIL=0
TOTAL=0

report() {
    local name="$1" result="$2" detail="$3"
    TOTAL=$((TOTAL+1))
    if [ "$result" = "PASS" ]; then
        PASS=$((PASS+1))
        echo "✅ PASS: $name"
    else
        FAIL=$((FAIL+1))
        echo "❌ FAIL: $name"
    fi
    [ -n "$detail" ] && echo "   → $detail"
}

echo "============================================"
echo "  QA TEST REPORT - Dedy ODS Portal"
echo "  $(date)"
echo "============================================"
echo ""

# ============ GROUP 1: UI Pages ============
echo "--- TEST GROUP 1: UI Pages (HTTP 200) ---"
for page in "/" "/login" "/dashboard" "/about" "/contact" "/docs"; do
    CODE=$(curl -s -o /dev/null -w "%{http_code}" "$BASE$page")
    if [ "$CODE" = "200" ]; then
        report "UI Page $page" "PASS" "HTTP $CODE"
    else
        report "UI Page $page" "FAIL" "Expected 200, got HTTP $CODE"
    fi
done
echo ""

# ============ GROUP 2: Login API ============
echo "--- TEST GROUP 2: Login API ---"

# 2a: Valid admin
RESP=$(curl -s -w "\nHTTP_CODE:%{http_code}" -X POST "$BASE/api/auth/login" \
    -H "Content-Type: application/json" \
    -d '{"username":"mad ded","password":"password123"}')
CODE=$(echo "$RESP" | grep "HTTP_CODE:" | cut -d: -f2)
BODY=$(echo "$RESP" | grep -v "HTTP_CODE:")
if [ "$CODE" = "200" ] && echo "$BODY" | grep -q "access_token"; then
    report "Login - valid admin (mad ded)" "PASS" "HTTP $CODE, token received"
    ADMIN_TOKEN=$(echo "$BODY" | python3 -c "import sys,json; print(json.load(sys.stdin).get('access_token',''))" 2>/dev/null)
else
    report "Login - valid admin (mad ded)" "FAIL" "HTTP $CODE, body: $BODY"
    ADMIN_TOKEN=""
fi

# 2b: Valid editor
RESP=$(curl -s -w "\nHTTP_CODE:%{http_code}" -X POST "$BASE/api/auth/login" \
    -H "Content-Type: application/json" \
    -d '{"username":"kirana","password":"password123"}')
CODE=$(echo "$RESP" | grep "HTTP_CODE:" | cut -d: -f2)
BODY=$(echo "$RESP" | grep -v "HTTP_CODE:")
if [ "$CODE" = "200" ] && echo "$BODY" | grep -q "access_token"; then
    report "Login - valid editor (kirana)" "PASS" "HTTP $CODE, token received"
else
    report "Login - valid editor (kirana)" "FAIL" "HTTP $CODE, body: $BODY"
fi

# 2c: Invalid credentials
RESP=$(curl -s -w "\nHTTP_CODE:%{http_code}" -X POST "$BASE/api/auth/login" \
    -H "Content-Type: application/json" \
    -d '{"username":"wrong","password":"wrong"}')
CODE=$(echo "$RESP" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$CODE" = "400" ] || [ "$CODE" = "401" ]; then
    report "Login - invalid credentials" "PASS" "HTTP $CODE (rejected)"
else
    report "Login - invalid credentials" "FAIL" "Expected 400/401, got HTTP $CODE"
fi

# 2d: Empty credentials
RESP=$(curl -s -w "\nHTTP_CODE:%{http_code}" -X POST "$BASE/api/auth/login" \
    -H "Content-Type: application/json" \
    -d '{"username":"","password":""}')
CODE=$(echo "$RESP" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$CODE" = "400" ] || [ "$CODE" = "401" ]; then
    report "Login - empty credentials" "PASS" "HTTP $CODE (rejected)"
else
    report "Login - empty credentials" "FAIL" "Expected 400/401, got HTTP $CODE"
fi

# 2e: Wrong password
RESP=$(curl -s -w "\nHTTP_CODE:%{http_code}" -X POST "$BASE/api/auth/login" \
    -H "Content-Type: application/json" \
    -d '{"username":"mad ded","password":"wrongpassword"}')
CODE=$(echo "$RESP" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$CODE" = "400" ] || [ "$CODE" = "401" ]; then
    report "Login - wrong password" "PASS" "HTTP $CODE (rejected)"
else
    report "Login - wrong password" "FAIL" "Expected 400/401, got HTTP $CODE"
fi

echo ""

# ============ GROUP 3: CRUD Articles ============
echo "--- TEST GROUP 3: CRUD Articles ---"

if [ -z "$ADMIN_TOKEN" ]; then
    echo "⚠️  No admin token, attempting re-login..."
    RESP=$(curl -s -X POST "$BASE/api/auth/login" \
        -H "Content-Type: application/json" \
        -d '{"username":"mad ded","password":"password123"}')
    ADMIN_TOKEN=$(echo "$RESP" | python3 -c "import sys,json; print(json.load(sys.stdin).get('access_token',''))" 2>/dev/null)
fi

echo "   Token: ${ADMIN_TOKEN:0:40}..."

# 3a: CREATE
RESP=$(curl -s -w "\nHTTP_CODE:%{http_code}" -X POST "$BASE/api/articles/" \
    -H "Authorization: Bearer $ADMIN_TOKEN" \
    -F "title=QA Test Article" \
    -F "content=This is a test article created by QA automation" \
    -F "image=@/dev/null;filename=")
CODE=$(echo "$RESP" | grep "HTTP_CODE:" | cut -d: -f2)
BODY=$(echo "$RESP" | grep -v "HTTP_CODE:")
if [ "$CODE" = "201" ] || [ "$CODE" = "200" ]; then
    report "CREATE article" "PASS" "HTTP $CODE"
    ARTICLE_ID=$(echo "$BODY" | python3 -c "import sys,json; print(json.load(sys.stdin).get('id',''))" 2>/dev/null)
    echo "   → Article ID: $ARTICLE_ID"
else
    report "CREATE article" "FAIL" "HTTP $CODE, body: $BODY"
    ARTICLE_ID=""
fi

# 3b: GET all
RESP=$(curl -s -w "\nHTTP_CODE:%{http_code}" "$BASE/api/articles/" \
    -H "Authorization: Bearer $ADMIN_TOKEN")
CODE=$(echo "$RESP" | grep "HTTP_CODE:" | cut -d: -f2)
BODY=$(echo "$RESP" | grep -v "HTTP_CODE:")
if [ "$CODE" = "200" ]; then
    COUNT=$(echo "$BODY" | python3 -c "import sys,json; d=json.load(sys.stdin); print(len(d))" 2>/dev/null)
    report "GET all articles" "PASS" "HTTP $CODE, count: $COUNT"
else
    report "GET all articles" "FAIL" "HTTP $CODE, body: $BODY"
fi

# 3c: GET single
if [ -n "$ARTICLE_ID" ]; then
    RESP=$(curl -s -w "\nHTTP_CODE:%{http_code}" "$BASE/api/articles/$ARTICLE_ID" \
        -H "Authorization: Bearer $ADMIN_TOKEN")
    CODE=$(echo "$RESP" | grep "HTTP_CODE:" | cut -d: -f2)
    if [ "$CODE" = "200" ]; then
        report "GET single article (ID:$ARTICLE_ID)" "PASS" "HTTP $CODE"
    else
        report "GET single article (ID:$ARTICLE_ID)" "FAIL" "HTTP $CODE"
    fi

    # 3d: UPDATE
    RESP=$(curl -s -w "\nHTTP_CODE:%{http_code}" -X PUT "$BASE/api/articles/$ARTICLE_ID" \
        -H "Authorization: Bearer $ADMIN_TOKEN" \
        -F "title=QA Test Article - UPDATED" \
        -F "content=Updated content by QA automation" \
        -F "image=@/dev/null;filename=")
    CODE=$(echo "$RESP" | grep "HTTP_CODE:" | cut -d: -f2)
    if [ "$CODE" = "200" ]; then
        report "UPDATE article (ID:$ARTICLE_ID)" "PASS" "HTTP $CODE"
    else
        BODY=$(echo "$RESP" | grep -v "HTTP_CODE:")
        report "UPDATE article (ID:$ARTICLE_ID)" "FAIL" "HTTP $CODE, body: $BODY"
    fi

    # 3e: DELETE
    RESP=$(curl -s -w "\nHTTP_CODE:%{http_code}" -X DELETE "$BASE/api/articles/$ARTICLE_ID" \
        -H "Authorization: Bearer $ADMIN_TOKEN")
    CODE=$(echo "$RESP" | grep "HTTP_CODE:" | cut -d: -f2)
    if [ "$CODE" = "204" ] || [ "$CODE" = "200" ]; then
        report "DELETE article (ID:$ARTICLE_ID)" "PASS" "HTTP $CODE"
    else
        report "DELETE article (ID:$ARTICLE_ID)" "FAIL" "HTTP $CODE"
    fi

    # 3f: Verify deletion
    RESP=$(curl -s -w "\nHTTP_CODE:%{http_code}" "$BASE/api/articles/$ARTICLE_ID" \
        -H "Authorization: Bearer $ADMIN_TOKEN")
    CODE=$(echo "$RESP" | grep "HTTP_CODE:" | cut -d: -f2)
    if [ "$CODE" = "404" ]; then
        report "Verify deletion (ID:$ARTICLE_ID)" "PASS" "HTTP $CODE (not found)"
    else
        report "Verify deletion (ID:$ARTICLE_ID)" "FAIL" "Expected 404, got HTTP $CODE"
    fi
else
    report "GET single article" "SKIP" "No article ID"
    report "UPDATE article" "SKIP" "No article ID"
    report "DELETE article" "SKIP" "No article ID"
    report "Verify deletion" "SKIP" "No article ID"
fi

echo ""

# ============ GROUP 4: Search ============
echo "--- TEST GROUP 4: Search Articles ---"

# Create a searchable article
RESP=$(curl -s -X POST "$BASE/api/articles/" \
    -H "Authorization: Bearer $ADMIN_TOKEN" \
    -F "title=UniqueSearchTerm XYZ123" \
    -F "content=This article has a unique search term for QA" \
    -F "image=@/dev/null;filename=")
SEARCH_ID=$(echo "$RESP" | python3 -c "import sys,json; print(json.load(sys.stdin).get('id',''))" 2>/dev/null)

# 4a: Search matching
RESP=$(curl -s -w "\nHTTP_CODE:%{http_code}" "$BASE/api/articles/search?q=UniqueSearchTerm")
CODE=$(echo "$RESP" | grep "HTTP_CODE:" | cut -d: -f2)
BODY=$(echo "$RESP" | grep -v "HTTP_CODE:")
if [ "$CODE" = "200" ] && echo "$BODY" | grep -qi "UniqueSearchTerm"; then
    report "Search - matching keyword" "PASS" "HTTP $CODE, results found"
else
    report "Search - matching keyword" "FAIL" "HTTP $CODE, body: $BODY"
fi

# 4b: Search no match
RESP=$(curl -s -w "\nHTTP_CODE:%{http_code}" "$BASE/api/articles/search?q=ZZZZNONEXISTENT999")
CODE=$(echo "$RESP" | grep "HTTP_CODE:" | cut -d: -f2)
BODY=$(echo "$RESP" | grep -v "HTTP_CODE:")
if [ "$CODE" = "200" ]; then
    report "Search - no match" "PASS" "HTTP $CODE (empty OK)"
else
    report "Search - no match" "FAIL" "HTTP $CODE, body: $BODY"
fi

# 4c: Search generic
RESP=$(curl -s -w "\nHTTP_CODE:%{http_code}" "$BASE/api/articles/search?q=QA")
CODE=$(echo "$RESP" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$CODE" = "200" ]; then
    report "Search - generic term 'QA'" "PASS" "HTTP $CODE"
else
    report "Search - generic term 'QA'" "FAIL" "HTTP $CODE"
fi

# 4d: Search empty query
RESP=$(curl -s -w "\nHTTP_CODE:%{http_code}" "$BASE/api/articles/search?q=")
CODE=$(echo "$RESP" | grep "HTTP_CODE:" | cut -d: -f2)
if [ "$CODE" = "422" ] || [ "$CODE" = "400" ]; then
    report "Search - empty query validation" "PASS" "HTTP $CODE (validated)"
else
    report "Search - empty query validation" "FAIL" "Expected 422/400, got HTTP $CODE"
fi

# Cleanup
[ -n "$SEARCH_ID" ] && curl -s -X DELETE "$BASE/api/articles/$SEARCH_ID" \
    -H "Authorization: Bearer $ADMIN_TOKEN" > /dev/null 2>&1

echo ""

# ============ GROUP 5: Static Assets ============
echo "--- TEST GROUP 5: Static Assets ---"

CODE=$(curl -s -o /dev/null -w "%{http_code}" "$BASE/tailwind.css")
if [ "$CODE" = "200" ]; then
    report "Static CSS - /tailwind.css" "PASS" "HTTP $CODE"
else
    report "Static CSS - /tailwind.css" "FAIL" "Expected 200, got HTTP $CODE"
fi

# Check alternate paths
for css in "/static/tailwind.css" "/css/tailwind.css"; do
    CODE=$(curl -s -o /dev/null -w "%{http_code}" "$BASE$css")
    if [ "$CODE" = "200" ]; then
        report "Static CSS - $css" "PASS" "HTTP $CODE"
    fi
done

echo ""

# ============ SUMMARY ============
echo "============================================"
echo "  QA TEST SUMMARY"
echo "============================================"
echo "  Total Tests : $TOTAL"
echo "  Passed      : $PASS"
echo "  Failed      : $FAIL"
echo "============================================"
if [ "$FAIL" -eq 0 ]; then
    echo "  ALL TESTS PASSED!"
else
    echo "  SOME TESTS FAILED - Review needed"
fi
echo "============================================"
