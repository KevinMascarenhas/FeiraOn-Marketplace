#!/usr/bin/env python3
"""Grava os dados de demonstração do FeiraOn no Cloud Firestore.

Usa só a biblioteca padrão do Python e o token do `gcloud` (quem roda o
script precisa ser dono/editor do projeto no Google Cloud). Como a escrita
é feita com credenciais do projeto, as regras de segurança não se aplicam.

Uso (no Cloud Shell do console do Firebase/Google Cloud, ou em qualquer
máquina com o gcloud logado):

    python3 seed.py --project feira-on-project
    python3 seed.py --project feira-on-project --admin-email voce@email.com

Valores especiais no JSON:
    "__now__", "__now-1d__", "__now+60d__"  -> data/hora relativa a agora
"""
import argparse
import datetime as dt
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.request

BASE = 'https://firestore.googleapis.com/v1'


def token():
    return subprocess.check_output(
        ['gcloud', 'auth', 'print-access-token'], text=True
    ).strip()


def request(method, url, body=None):
    data = None if body is None else json.dumps(body).encode()
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header('Authorization', f'Bearer {TOKEN}')
    req.add_header('Content-Type', 'application/json')
    try:
        with urllib.request.urlopen(req) as res:
            return json.loads(res.read() or b'{}')
    except urllib.error.HTTPError as e:
        sys.exit(f'Erro {e.code} em {url}:\n{e.read().decode()}')


def timestamp(marker):
    now = dt.datetime.now(dt.timezone.utc)
    m = re.fullmatch(r'__now(?:([+-])(\d+)d)?__', marker)
    if m.group(1):
        days = int(m.group(2)) * (1 if m.group(1) == '+' else -1)
        now += dt.timedelta(days=days)
    return now.isoformat().replace('+00:00', 'Z')


def to_value(v):
    if v is None:
        return {'nullValue': None}
    if isinstance(v, bool):
        return {'booleanValue': v}
    if isinstance(v, int):
        return {'integerValue': str(v)}
    if isinstance(v, float):
        return {'doubleValue': v}
    if isinstance(v, str):
        if re.fullmatch(r'__now(?:[+-]\d+d)?__', v):
            return {'timestampValue': timestamp(v)}
        return {'stringValue': v}
    if isinstance(v, list):
        return {'arrayValue': {'values': [to_value(x) for x in v]}}
    if isinstance(v, dict):
        return {'mapValue': {'fields': {k: to_value(x) for k, x in v.items()}}}
    raise TypeError(type(v))


def clear_reviews(root, paths):
    """Apaga as avaliações já gravadas das lojas e produtos do seed.

    O seed não traz avaliações (notas zeradas); sem isso, avaliações antigas
    continuariam aparecendo com a nota zerada.
    """
    deletes = []
    for path in paths:
        parts = path.split('/')
        if len(parts) != 2 or parts[0] not in ('stores', 'products'):
            continue
        page = ''
        while True:
            url = f'{BASE}/{root}/{path}/reviews?pageSize=300'
            if page:
                url += f'&pageToken={page}'
            res = request('GET', url)
            deletes += [{'delete': d['name']} for d in res.get('documents', [])]
            page = res.get('nextPageToken')
            if not page:
                break
    for i in range(0, len(deletes), 400):
        request('POST', f'{BASE}/{root}:commit', {'writes': deletes[i:i + 400]})
    return len(deletes)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--project', required=True)
    parser.add_argument('--data', default=os.path.join(
        os.path.dirname(os.path.abspath(__file__)),
        '..', '..', 'assets', 'seed', 'seed_data.json'))
    parser.add_argument('--admin-email',
                        help='muda o role do usuário com este e-mail para admin')
    args = parser.parse_args()

    global TOKEN
    TOKEN = token()
    root = f'projects/{args.project}/databases/(default)/documents'
    docs = json.load(open(args.data, encoding='utf-8'))

    removed = clear_reviews(root, docs.keys())
    print(f'{removed} avaliações antigas apagadas.')
    writes = [
        {'update': {'name': f'{root}/{path}',
                    'fields': {k: to_value(v) for k, v in data.items()}}}
        for path, data in docs.items()
    ]
    for i in range(0, len(writes), 400):
        request('POST', f'{BASE}/{root}:commit', {'writes': writes[i:i + 400]})
    print(f'{len(writes)} documentos gravados.')

    if args.admin_email:
        found = request('POST', f'{BASE}/{root}:runQuery', {
            'structuredQuery': {
                'from': [{'collectionId': 'users'}],
                'where': {'fieldFilter': {
                    'field': {'fieldPath': 'email'}, 'op': 'EQUAL',
                    'value': {'stringValue': args.admin_email}}},
            }})
        names = [r['document']['name'] for r in found if 'document' in r]
        if not names:
            sys.exit(f'Nenhum usuário com e-mail {args.admin_email} em users/.')
        for name in names:
            request('PATCH', f'{BASE}/{name}?updateMask.fieldPaths=role',
                    {'fields': {'role': {'stringValue': 'admin'}}})
            print(f'role=admin em {name.split("/documents/")[1]}')


if __name__ == '__main__':
    main()
