import sys, psycopg2
c = psycopg2.connect(host='127.0.0.1', port=55432, user='postgres', dbname='finance_dev')
cur = c.cursor()
for q in sys.argv[1:]:
    cur.execute(q)
    for r in cur.fetchall(): print(r)
