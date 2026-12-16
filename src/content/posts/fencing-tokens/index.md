---
title: Fencing Tokens
description: "Dive into fencing tokens: a mechanism for locked resources to reject writes from previous lock holders after a newer lock holder has begun writing."
date: 2026-12-16
cardImage: ./fencing-timeline.png
tags: [dev, musings]
---

In any distributed system, acquiring a lock has to have some specified _lease duration_. If the current holder of the lock loses power, crashes, becomes disconnected from the network, etc., the rest of the system needs some way to recover: a lease expiration allows the next worker in line to grab the lock and continue working.

The problem is, when a lease expires, we don't actually _know_ that the current lock holder has crashed or powered off. Here's a classic timeline:

1. `WorkerA` acquires lock and starts writing.
2. `WorkerA` freezes for 31 seconds (bad GC pause, VM migration, some hardware device issue).
3. Lease expires and `WorkerB` acquires lock.
4. `WorkerA` finally unfreezes and continues writing, none the wiser.

Now we have two workers that both believe they have the lock, potentially writing to the same resource at the same time.

One proposed fix for this situation is a **fencing token**: a monotonically increasing number, incremented each time the lock is acquired. Every time a worker does a write, it includes its fencing token. The resource being written to keeps track of the highest token seen; if the token included is lower, it rejects the attempted write. With a fencing token, the timeline above would look like this:

1. `WorkerA` acquires lock (token=`33`) and starts writing.
2. `WorkerA` freezes for 31 seconds.
3. Lease expires and `WorkerB` acquires lock (token=`34`) and starts writing.
4. `WorkerA` finally unfreezes and starts writing data again, but gets an error (token `33` is lower than `34`).

<div class="borderless">

![Fencing Token in Action](./fencing-timeline.svg)

</div class="borderless">

## Fences must be atomic

Where a fencing token gets checked matters. If the worker does the checking itself, we are just reintroducing the race that our lock was intended to solve in the first place. For example, imagine this worker code:

```ts
function write(data: string, token: number) {
  const currentHighest = server.getHighestToken();
  // -> what if we froze right here?
  if (token < currentHighest) {
    throw new Error(`Rejected: stale token ${token} < ${currentHighest}`);
  }
  // -> or right here?
  server.write(data);
}
```

To provide the guarantees we want from a fencing token, there really needs to be a single atomic check-and-write, which means it takes place on the server, not on the client. To provide us any safety, the API we use to talk to the server would need to look more like this:

```ts
function write(data: string, token: number) {
  server.write(data, { fencingToken: token });
  // Successfully writes OR returns an error about our token
}
```

## Everyday fencing tokens

Many applications use fencing tokens but don't necessarily call them that; things like HTTP ETags, S3 & DynamoDB conditional writes, Kubernetes `resourceVersion`, SQL tables with version columns, etc., are all variations of fencing tokens.

For example:

```sql
UPDATE clients
  SET outstanding_orders = $1, version = version + 1
  WHERE id = $2 AND version = $3
```

We may have some background worker process, iterating through clients, doing some processing, and updating their outstanding orders. This "versioning" scheme ensures that when we update the client's outstanding orders total, if somebody else updated the record while we were working, our update will "fail" (the call will return 0 rows updated instead of the expected 1), and we'll know we need to try processing this client again.

## Same-machine locks

It's worth pointing out that this "lease and fence" approach is required for _distributed systems_, systems made up of multiple computers. It's not a requirement for multi-threaded or multi-process coordination on the _same machine_. That's because on a single machine, we don't have to guess: we can confirm the previous lock holder is dead (or kill it and wait for it to exit) before continuing.

For many types of locks, you don't even have to write code for this; the kernel itself will provide some level of atomic guarantees that you can rely on. Which is lucky for us, otherwise, there would be nowhere to _run_ the atomic token-check-and-write operations we need on the servers that our clients are talking to!

## The limits of fencing tokens

There's a real practical limitation of fencing tokens: they are only useful when the _resource you are talking to_ (server, database, API) accepts them and honors them, performing the check-and-write atomically. There are many situations in which that is _not_ the case.

Imagine, for example, you are building a queue worker for handling billing transactions, and you want workers spread across a variety of machines to enter a certain critical section one at a time (perhaps it calls the billing vendor's brittle API, does some other logging calls, updates some records, etc.). Adding a fencing token won't help you here, and getting the _desired behavior_ will require careful thought about the order of operations and the types of guarantees you want your system to provide.

If you're interested in some debate about how and when to use fencing tokens safely, I suggest Martin Kleppmann's [How to do distributed locking](https://martin.kleppmann.com/2016/02/08/how-to-do-distributed-locking.html) post, and Salvatore Sanfilippo's response, [Is Redlock safe?](https://antirez.com/news/101) -- it's a treasure trove of arguments about lock safety, timing, and the usefulness of fencing tokens in general.