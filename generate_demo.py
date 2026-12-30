"""Generate a deterministic fictional dataset. No external or real venture records used."""
from pathlib import Path
import random
import sqlite3
import datetime
BASE=Path(__file__).resolve().parent
ASOF="2024-12-31"
CATEGORIES=["software","fintech","healthtech","education","cleantech","commerce"]
COUNTRIES=["USA","GBR","CAN","DEU","IND","SGP"]
def insert(conn, table, rows):
    if rows:
        conn.executemany("INSERT INTO "+table+" VALUES ("+",".join("?" for _ in rows[0])+")",rows)
def build(conn):
    R=random.Random(2026)
    conn.execute("PRAGMA foreign_keys=ON")
    conn.executescript((BASE/"schema.sql").read_text())
    companies=[]; funds=[]; rounds=[]; investments=[]; acquisitions=[]; people=[]; education=[]
    for f in range(1,25):
        funds.append([f,f"Demo Fund {f:02d}",f"{2010+f%8}-01-01",None,None,R.choice(COUNTRIES),0,0,R.randrange(1,8),"2018-01-01",ASOF])
    acquired=set(R.sample(list(range(11,121)),18))
    closed=set(R.sample([i for i in range(11,121) if i not in acquired],15))
    for i in range(1,121):
        date=f"{R.randint(2015,2021)}-01-01"
        status="acquired" if i in acquired else "closed" if i in closed else "operating"
        companies.append([i,f"Demo Venture {i:03d}",R.choice(CATEGORIES),status,date,"2024-12-01" if status=="closed" else None,None,None,R.choice(COUNTRIES),0,0,0,R.randrange(0,12),"2018-01-01",ASOF])
        count=R.choices([0,1,2,3,4],[8,25,35,24,8])[0]
        start=max(2018,int(date[:4]))
        for k in range(count):
            rid=len(rounds)+1
            amount=R.randint(2,25)*[100000,500000,1000000,2000000][k]
            if R.random()<.045: amount=None
            n=R.randint(1,4)
            round_date=f"{start+k}-{R.randint(2,11):02d}-15"
            rounds.append([rid,i,round_date,["seed","series_a","series_b","series_c"][k],amount,None if amount is None or R.random()<.25 else amount*R.randint(2,6),n,int(k==0),int(k==count-1),round_date,ASOF])
            for f in R.sample(range(1,25),n):
                investments.append([len(investments)+1,rid,i,f,round_date,ASOF])
        # Preserve zero vs unknown total; partial amounts represented as unknown total.
        own=[x[4] for x in rounds if x[1]==i]
        companies[-1][10]=count
        companies[-1][11]=None if any(x is None for x in own) else sum(own)
        if i in acquired:
            acquisitions.append([len(acquisitions)+1,R.randint(1,10),i,R.choice(["cash","stock","mixed"]),None if R.random()<.30 else R.randint(10,250)*1000000,"2024-12-15","2024-12-15",ASOF])
        for _ in range(R.randint(1,4)):
            pid=len(people)+1
            people.append([pid,f"DemoPerson{pid:03d}","Example",i,None,"2018-01-01",ASOF])
            for _ in range(R.choices([0,1,2],[25,60,15])[0]):
                education.append([len(education)+1,pid,R.choice(["Bachelor","Master","MBA","Doctorate"]),f"Demo Institute {R.randint(1,12):02d}",f"{R.randint(2000,2016)}-06-01","2018-01-01",ASOF])
    for f in funds:
        related=[x for x in investments if x[3]==f[0]]
        f[6]=len({x[1] for x in related}); f[7]=len({x[2] for x in related})
    for t,rows in [("company",companies),("fund",funds),("funding_round",rounds),("investment",investments),("acquisition",acquisitions),("people",people),("education",education)]:
        insert(conn,t,rows)
    conn.commit()
if __name__=="__main__":
    import argparse
    p=argparse.ArgumentParser()
    p.add_argument("--output",type=Path,default=BASE/"venture_demo.sqlite")
    args=p.parse_args()
    if args.output.exists():
        raise SystemExit("Refusing to overwrite an existing database. Choose --output with a new file path.")
    with sqlite3.connect(args.output) as c: build(c)
    print(f"Created {args.output}")
