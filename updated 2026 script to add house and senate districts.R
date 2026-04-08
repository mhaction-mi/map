#updated house senate districts

#how to run this file
# Proceed by running each line, one by one using Ctrl + Enter
# If any errors appear in the console, adjust accordingly.

# start HERE ->
library(sf)
library(dplyr)
library(readxl)
library(lwgeom)
library(tidygeocoder)

# read in the file obtained from LARA - this is specific to EXCEL files ending in .xlsx
lara_df <- read_xlsx("Michigan MHCs - LARA 012026.xlsx") #change this filename
lara_df$County <- str_to_title(lara_df$County)
lara_df$Zip_Code <- as.character(lara_df$Zip_Code)

house_districts <- st_read("Michigan_State_House_Districts_2021.json")  # Map Layer (Geographic Boundaries)
senate_districts <- st_read("Michigan_State_Senate_Districts_2021.json") # Senate map layer districts


#geocodes all rows with their corresponding lat and lon based off the address.
geolara_arcgis <- lara_df %>%
  geocode(
    address = Location_Address,
    method = "arcgis",
    lat = latitude,
    long = longitude
  )

#creates a file named geolara_df.csv that contains all lat/long data. no need to use this though.
write.csv(geolara_arcgis, "geolara_df.csv")

#prepares to (based on lat/lon data) determine what house/senate district each MHC is in
lara_sf <- st_as_sf(geolara_arcgis,
                    coords = c("longitude", "latitude"),
                    crs = 4326)

house_districts <- st_transform(house_districts, st_crs(lara_sf))
senate_districts <- st_transform(senate_districts, st_crs(lara_sf))
house_districts <- st_make_valid(house_districts)
senate_districts <- st_make_valid(senate_districts)

sf_use_s2(FALSE) # RUN THIS TO MAKE GEO NON SPHERICAL AND PLANAR

lara_with_districts <- st_join(lara_sf, house_districts, join = st_intersects)

lara_with_house <- lara_with_districts %>%
  mutate(`House district` = NAME)

lara_with_house <- lara_with_house %>%
  select(-geometry,-ShapeSTLength,-ShapeSTArea,-PENINSULA,-LAYOUT,-VER,-ACRES,
         -SQMILES,-SQKM,-URL,-PARTY,-LEGISLATOR,-TYPE,-LABEL,-NAME,-OBJECTID)

lara_with_house_senate <- st_join(lara_with_house, senate_districts, join = st_intersects)

lara_with_house_senate <- lara_with_house_senate %>%
  mutate(`Senate district` = NAME)

lara_with_house_senate <- lara_with_house_senate %>%
  select(-geometry,-ShapeSTLength,-ShapeSTArea,-PENINSULA,-LAYOUT,-VER,-ACRES,
         -SQMILES,-SQKM,-URL,-PARTY,-LEGISLATOR,-TYPE,-LABEL,-NAME,-OBJECTID)
lara_with_house_senate <- lara_with_house_senate %>%
  st_drop_geometry()

lara_final <- bind_cols(lara_with_house_senate, geolara_arcgis %>% select(latitude, longitude))

# DEFINITELY RUN THIS LINE, as this is what gets you your USABLE DATA 
write.csv(lara_final, "lara_house-senate_districts_coords_2026.csv") # feel free to change the year
