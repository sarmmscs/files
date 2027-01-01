# Model input package

Keep `Iran_Paperr.m` and `iran_data.csv` together. The MATLAB manager reads the data file from its working folder.

In MATLAB, set the Current Folder to this `model/` directory, then run:

```matlab
runDir = Iran_Paper;
```

The CSV is the prepared quarterly input used by the model, not an untouched raw source database. See `../data/source-documents/` for the source document archived separately.
