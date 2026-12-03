#!/bin/bash
mvn compile && java -cp "target/classes:$(cat cp.txt)" mr.supnum.bib.impl.Serveur
