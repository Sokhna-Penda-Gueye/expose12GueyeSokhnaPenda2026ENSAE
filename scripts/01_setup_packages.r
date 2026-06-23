# 01_setup_packages.R
# Installation et chargement des packages nécessaires

pkgs_cran <- c("sf", "terra", "exactextractr", "dplyr", "tidyr",
               "ggplot2", "tmap", "car", "mgcv", "corrplot", "hdf5r",
               "httr", "readxl", "lmtest")
install.packages(setdiff(pkgs_cran, installed.packages()[,"Package"]))

library(sf)
library(terra)
library(exactextractr)
library(dplyr)
library(tidyr)
library(ggplot2)
library(tmap)
library(car)
library(mgcv)
library(corrplot)
library(hdf5r)
library(httr)
library(readxl)
library(lmtest)