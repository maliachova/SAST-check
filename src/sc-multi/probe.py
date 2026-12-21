import os, hashlib
PASSWORD = "hunter2"
def run(x):
    eval(x)
    return hashlib.md5(x.encode()).hexdigest()
